"""Registro, inicio de sesion y datos del usuario autenticado."""
import datetime as dt
import re

import pyodbc

from flask import Blueprint, g, jsonify, request
from werkzeug.security import check_password_hash, generate_password_hash

from .auditoria import auditar
from .db import conexion, fetch_all, fetch_one
from .errors import ApiError
from .security import emitir_token, requiere_sesion

bp = Blueprint("auth", __name__, url_prefix="/api/auth")

# Hash de relleno: se compara aunque el correo no exista, para que la respuesta no revele
# por su duracion si el usuario existe.
_HASH_RELLENO = generate_password_hash("relleno-no-valido")

_RE_CORREO = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
_RE_CEDULA = re.compile(r"^\d{10}$")
_RE_TELEFONO = re.compile(r"^[0-9+ ]{7,20}$")


def _json() -> dict:
    cuerpo = request.get_json(silent=True)
    if not isinstance(cuerpo, dict):
        raise ApiError(400, "El cuerpo debe ser un objeto JSON.")
    return cuerpo


def _validar_registro(d: dict) -> dict:
    errores = {}
    if not _RE_CEDULA.match(str(d.get("cedula", ""))):
        errores["cedula"] = "Debe tener 10 digitos."
    for campo in ("nombres", "apellidos"):
        valor = str(d.get(campo, "")).strip()
        if not valor or len(valor) > 80:
            errores[campo] = "Es obligatorio y admite hasta 80 caracteres."
    correo = str(d.get("correo", "")).strip()
    if not _RE_CORREO.match(correo) or len(correo) > 150:
        errores["correo"] = "Correo electronico invalido."
    password = d.get("password", "")
    if not isinstance(password, str) or not 8 <= len(password) <= 128:
        errores["password"] = "Debe tener entre 8 y 128 caracteres."
    try:
        nacimiento = dt.date.fromisoformat(str(d.get("fecha_nacimiento", "")))
        if not dt.date(1900, 1, 1) <= nacimiento <= dt.date.today():
            raise ValueError
    except ValueError:
        errores["fecha_nacimiento"] = "Use el formato AAAA-MM-DD con una fecha valida."
        nacimiento = None
    telefono = d.get("telefono")
    if telefono not in (None, "") and not _RE_TELEFONO.match(str(telefono)):
        errores["telefono"] = "Telefono invalido."
    if errores:
        raise ApiError(400, "Datos invalidos.", errores)
    return {
        "cedula": str(d["cedula"]), "nombres": str(d["nombres"]).strip(), "apellidos": str(d["apellidos"]).strip(),
        "correo": correo.lower(), "password": password, "fecha_nacimiento": nacimiento,
        "telefono": str(telefono) if telefono else None,
    }


@bp.post("/registro")
def registro():
    d = _validar_registro(_json())
    sql = """
        SET NOCOUNT ON; SET XACT_ABORT ON;
        DECLARE @u INT, @p INT;
        BEGIN TRY
            BEGIN TRANSACTION;
            INSERT INTO dbo.usuario (id_rol, correo, password_hash)
            SELECT id_rol, ?, ? FROM dbo.rol WHERE nombre = 'PACIENTE';
            SET @u = SCOPE_IDENTITY();
            INSERT INTO dbo.paciente (id_usuario, cedula, nombres, apellidos, fecha_nacimiento, telefono)
            VALUES (@u, ?, ?, ?, ?, ?);
            SET @p = SCOPE_IDENTITY();
            COMMIT TRANSACTION;
            SELECT @p AS id_paciente, @u AS id_usuario;
        END TRY
        BEGIN CATCH
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
            THROW;
        END CATCH
    """
    params = (d["correo"], generate_password_hash(d["password"]), d["cedula"], d["nombres"],
              d["apellidos"], d["fecha_nacimiento"], d["telefono"])
    with conexion() as conn:
        fila = conn.cursor().execute(sql, params).fetchone()
    auditar("REGISTRO", "paciente", fila.id_paciente, d["correo"],
            usuario={"sub": fila.id_usuario, "rol": "PACIENTE"})
    return jsonify(id_paciente=fila.id_paciente, id_usuario=fila.id_usuario), 201


@bp.post("/login")
def login():
    d = _json()
    correo = str(d.get("correo", "")).strip().lower()
    password = d.get("password", "")
    if not correo or not isinstance(password, str) or not password:
        raise ApiError(400, "Indique correo y contrasena.")

    usuario = fetch_one(
        """
        SELECT u.id_usuario, u.correo, u.password_hash, u.activo, u.id_rol, r.nombre AS rol,
               p.id_paciente, m.id_medico, l.id_laboratorista
        FROM dbo.usuario u
        JOIN dbo.rol r ON r.id_rol = u.id_rol
        LEFT JOIN dbo.paciente p ON p.id_usuario = u.id_usuario
        LEFT JOIN dbo.medico m ON m.id_usuario = u.id_usuario
        LEFT JOIN dbo.laboratorista l ON l.id_usuario = u.id_usuario
        WHERE u.correo = ?
        """,
        (correo,),
    )
    hash_guardado = usuario["password_hash"] if usuario else _HASH_RELLENO
    correcta = check_password_hash(hash_guardado, password)
    if not usuario or not correcta or not usuario["activo"]:
        auditar("LOGIN_FALLIDO", None, None, f"correo {correo}", usuario=None)
        raise ApiError(401, "Correo o contrasena incorrectos.")

    permisos = [
        f["codigo"]
        for f in fetch_all(
            "SELECT p.codigo FROM dbo.rol_permiso rp JOIN dbo.permiso p ON p.id_permiso = rp.id_permiso "
            "WHERE rp.id_rol = ? ORDER BY p.codigo",
            (usuario["id_rol"],),
        )
    ]
    datos = {**usuario, "permisos": permisos}
    token, segundos = emitir_token(datos)
    auditar("LOGIN_OK", "usuario", usuario["id_usuario"], f"correo {correo}",
            usuario={"sub": usuario["id_usuario"], "rol": usuario["rol"]})
    return jsonify(
        token=token, tipo="Bearer", expira_en=segundos,
        usuario={"id_usuario": usuario["id_usuario"], "correo": usuario["correo"], "rol": usuario["rol"],
                 "permisos": permisos, "id_paciente": usuario["id_paciente"], "id_medico": usuario["id_medico"],
                 "id_laboratorista": usuario["id_laboratorista"]},
    )


@bp.get("/yo")
@requiere_sesion
def yo():
    u = g.usuario
    try:
        perfil = fetch_one(
            "SELECT COALESCE(p.nombres + ' ' + p.apellidos, m.nombres + ' ' + m.apellidos, "
            "l.nombres + ' ' + l.apellidos) AS nombre FROM dbo.usuario x "
            "LEFT JOIN dbo.paciente p ON p.id_usuario = x.id_usuario LEFT JOIN dbo.medico m ON m.id_usuario = x.id_usuario "
            "LEFT JOIN dbo.laboratorista l ON l.id_usuario = x.id_usuario WHERE x.id_usuario = ?", (int(u["sub"]),))
    except pyodbc.Error:
        perfil = None   # en contingencia el saludo no es esencial: se responde sin nombre
    return jsonify(id_usuario=int(u["sub"]), correo=u["correo"], rol=u["rol"], permisos=u["permisos"],
                   nombre=(perfil or {}).get("nombre"))
