"""Servicio de examenes y resultados: catalogo de examenes (publico para consulta, administrable)."""
from flask import Blueprint, jsonify, request

from .auditoria import auditar
from .db import conexion, fetch_all, fetch_one
from .errors import ApiError
from .security import requiere_permiso

bp = Blueprint("examenes", __name__, url_prefix="/api")

COLUMNAS = ("id_tipo_examen, codigo, nombre, descripcion, unidad, valor_referencia_min, "
            "valor_referencia_max, precio")


@bp.get("/examenes")
def catalogo():
    return jsonify(fetch_all(f"SELECT {COLUMNAS} FROM dbo.tipo_examen WHERE activo = 1 ORDER BY nombre"))


@bp.get("/admin/examenes")
@requiere_permiso("tipo_examen:gestionar")
def catalogo_completo():
    return jsonify(fetch_all(f"SELECT {COLUMNAS}, activo FROM dbo.tipo_examen ORDER BY nombre"))


def _numero(valor):
    return isinstance(valor, (int, float)) and not isinstance(valor, bool)


def _validar(d) -> dict:
    if not isinstance(d, dict):
        raise ApiError(400, "El cuerpo debe ser un objeto JSON.")
    errores = {}
    for campo, maximo in (("codigo", 20), ("nombre", 100)):
        v = d.get(campo)
        if not isinstance(v, str) or not v.strip() or len(v) > maximo:
            errores[campo] = f"Es obligatorio y admite hasta {maximo} caracteres."
    descripcion = d.get("descripcion")
    if descripcion is not None and (not isinstance(descripcion, str) or len(descripcion) > 300):
        errores["descripcion"] = "Admite hasta 300 caracteres."
    unidad = d.get("unidad")
    if unidad is not None and (not isinstance(unidad, str) or len(unidad) > 20):
        errores["unidad"] = "Admite hasta 20 caracteres."
    minimo, maximo = d.get("valor_referencia_min"), d.get("valor_referencia_max")
    for campo, v in (("valor_referencia_min", minimo), ("valor_referencia_max", maximo)):
        if v is not None and not _numero(v):
            errores[campo] = "Debe ser un numero."
    if not errores and minimo is not None and maximo is not None and minimo > maximo:
        errores["valor_referencia_min"] = "No puede ser mayor que el maximo."
    precio = d.get("precio")
    if not _numero(precio) or precio < 0 or precio > 99999999:
        errores["precio"] = "Debe ser un numero mayor o igual a cero."
    activo = d.get("activo", True)
    if not isinstance(activo, bool):
        errores["activo"] = "Debe ser verdadero o falso."
    if errores:
        raise ApiError(400, "Datos invalidos.", errores)
    return {"codigo": d["codigo"].strip().upper(), "nombre": d["nombre"].strip(),
            "descripcion": descripcion or None, "unidad": unidad or None,
            "min": minimo, "max": maximo, "precio": round(float(precio), 2), "activo": activo}


@bp.post("/examenes")
@requiere_permiso("tipo_examen:gestionar")
def crear():
    e = _validar(request.get_json(silent=True))
    with conexion() as conn:
        id_examen = conn.cursor().execute(
            "SET NOCOUNT ON; INSERT INTO dbo.tipo_examen (codigo, nombre, descripcion, unidad, valor_referencia_min, "
            "valor_referencia_max, precio, activo) VALUES (?, ?, ?, ?, ?, ?, ?, ?); SELECT CAST(SCOPE_IDENTITY() AS INT);",
            (e["codigo"], e["nombre"], e["descripcion"], e["unidad"], e["min"], e["max"], e["precio"], int(e["activo"]))
        ).fetchone()[0]
    auditar("EXAMEN_CREADO", "tipo_examen", id_examen, e["codigo"])
    return jsonify(id_tipo_examen=id_examen, codigo=e["codigo"]), 201


@bp.put("/examenes/<int:id_examen>")
@requiere_permiso("tipo_examen:gestionar")
def modificar(id_examen: int):
    e = _validar(request.get_json(silent=True))
    if not fetch_one("SELECT 1 AS ok FROM dbo.tipo_examen WHERE id_tipo_examen = ?", (id_examen,)):
        raise ApiError(404, "El examen no existe.")
    with conexion() as conn:
        conn.cursor().execute(
            "UPDATE dbo.tipo_examen SET codigo = ?, nombre = ?, descripcion = ?, unidad = ?, valor_referencia_min = ?, "
            "valor_referencia_max = ?, precio = ?, activo = ? WHERE id_tipo_examen = ?",
            (e["codigo"], e["nombre"], e["descripcion"], e["unidad"], e["min"], e["max"], e["precio"],
             int(e["activo"]), id_examen))
    auditar("EXAMEN_MODIFICADO", "tipo_examen", id_examen, e["codigo"])
    return jsonify(id_tipo_examen=id_examen)
