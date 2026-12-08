"""Administracion de usuarios y roles. Los pacientes se registran por su cuenta; el resto lo crea el administrador."""
import re

from flask import Blueprint, g, jsonify, request
from werkzeug.security import generate_password_hash

from .auditoria import auditar
from .db import conexion, fetch_all, fetch_one
from .errors import ApiError
from .security import requiere_permiso

bp = Blueprint("usuarios", __name__, url_prefix="/api/admin")

ROLES_CREABLES = ("LABORATORISTA", "MEDICO", "ADMINISTRADOR", "SISTEMA_EXTERNO")
_RE_CORREO = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")

# Un lote por rol: usuario y perfil se crean juntos o no se crea nada.
_LOTE = """
SET NOCOUNT ON; SET XACT_ABORT ON;
DECLARE @u INT;
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.usuario (id_rol, correo, password_hash) SELECT id_rol, ?, ? FROM dbo.rol WHERE nombre = ?;
    SET @u = SCOPE_IDENTITY();
    {perfil}
    COMMIT TRANSACTION;
    SELECT @u AS id_usuario;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH
"""
_PERFIL = {
    "LABORATORISTA": "INSERT INTO dbo.laboratorista (id_usuario, nombres, apellidos) VALUES (@u, ?, ?);",
    "MEDICO": "INSERT INTO dbo.medico (id_usuario, nombres, apellidos, especialidad, registro_profesional) "
              "VALUES (@u, ?, ?, ?, ?);",
    "ADMINISTRADOR": "", "SISTEMA_EXTERNO": "",
}


def _texto(d, campo, errores, maximo=80, obligatorio=True):
    v = d.get(campo)
    if not isinstance(v, str) or not v.strip() or len(v) > maximo:
        if obligatorio:
            errores[campo] = f"Es obligatorio y admite hasta {maximo} caracteres."
        return None
    return v.strip()


@bp.get("/usuarios")
@requiere_permiso("usuario:gestionar")
def listar():
    return jsonify(fetch_all(
        "SELECT u.id_usuario, u.correo, r.nombre AS rol, u.activo, u.fecha_creacion, "
        "COALESCE(p.nombres + ' ' + p.apellidos, m.nombres + ' ' + m.apellidos, "
        "         l.nombres + ' ' + l.apellidos) AS nombre "
        "FROM dbo.usuario u JOIN dbo.rol r ON r.id_rol = u.id_rol "
        "LEFT JOIN dbo.paciente p ON p.id_usuario = u.id_usuario "
        "LEFT JOIN dbo.medico m ON m.id_usuario = u.id_usuario "
        "LEFT JOIN dbo.laboratorista l ON l.id_usuario = u.id_usuario ORDER BY u.id_usuario"))


@bp.post("/usuarios")
@requiere_permiso("usuario:gestionar")
def crear():
    d = request.get_json(silent=True)
    if not isinstance(d, dict):
        raise ApiError(400, "El cuerpo debe ser un objeto JSON.")
    errores = {}
    rol = d.get("rol")
    if rol not in ROLES_CREABLES:
        errores["rol"] = f"Debe ser uno de: {', '.join(ROLES_CREABLES)} (los pacientes se registran solos)."
    correo = str(d.get("correo", "")).strip().lower()
    if not _RE_CORREO.match(correo) or len(correo) > 150:
        errores["correo"] = "Correo electronico invalido."
    password = d.get("password")
    if not isinstance(password, str) or not 8 <= len(password) <= 128:
        errores["password"] = "Debe tener entre 8 y 128 caracteres."
    perfil = []
    if rol in ("LABORATORISTA", "MEDICO"):
        perfil = [_texto(d, "nombres", errores), _texto(d, "apellidos", errores)]
    if rol == "MEDICO":
        perfil += [_texto(d, "especialidad", errores), _texto(d, "registro_profesional", errores, 30)]
    if errores:
        raise ApiError(400, "Datos invalidos.", errores)

    with conexion() as conn:
        fila = conn.cursor().execute(_LOTE.format(perfil=_PERFIL[rol]),
                                     (correo, generate_password_hash(password), rol, *perfil)).fetchone()
    auditar("USUARIO_CREADO", "usuario", fila.id_usuario, f"{rol} {correo}")
    return jsonify(id_usuario=fila.id_usuario, rol=rol), 201


@bp.put("/usuarios/<int:id_usuario>/activo")
@requiere_permiso("usuario:gestionar")
def activar(id_usuario: int):
    d = request.get_json(silent=True)
    activo = d.get("activo") if isinstance(d, dict) else None
    if not isinstance(activo, bool):
        raise ApiError(400, "Datos invalidos.", {"activo": "Debe ser verdadero o falso."})
    if id_usuario == int(g.usuario["sub"]) and not activo:
        raise ApiError(409, "No puede desactivar su propia cuenta.")
    if not fetch_one("SELECT 1 AS ok FROM dbo.usuario WHERE id_usuario = ?", (id_usuario,)):
        raise ApiError(404, "El usuario no existe.")
    with conexion() as conn:
        conn.cursor().execute("UPDATE dbo.usuario SET activo = ? WHERE id_usuario = ?", (int(activo), id_usuario))
    auditar("USUARIO_ACTIVADO" if activo else "USUARIO_DESACTIVADO", "usuario", id_usuario)
    return jsonify(id_usuario=id_usuario, activo=activo)
