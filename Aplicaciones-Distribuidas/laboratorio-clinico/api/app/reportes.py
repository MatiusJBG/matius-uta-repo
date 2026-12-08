"""Reporte administrativo: citas e ingresos por rango de fechas (JSON y PDF)."""
import datetime as dt

from flask import Blueprint, Response, jsonify, request

from . import informes
from .db import fetch_all
from .errors import ApiError
from .security import requiere_permiso

bp = Blueprint("reportes", __name__, url_prefix="/api/reportes")


def _rango() -> tuple[dt.date, dt.date]:
    errores = {}
    fechas = {}
    for campo in ("desde", "hasta"):
        try:
            fechas[campo] = dt.date.fromisoformat(request.args.get(campo, ""))
        except ValueError:
            errores[campo] = "Use el formato AAAA-MM-DD."
    if errores:
        raise ApiError(400, "Datos invalidos.", errores)
    if fechas["desde"] > fechas["hasta"]:
        raise ApiError(400, "Datos invalidos.", {"desde": "No puede ser posterior a 'hasta'."})
    return fechas["desde"], fechas["hasta"]


def resumen(desde: dt.date, hasta: dt.date) -> dict:
    citas = fetch_all(
        "SELECT CAST(f.inicio AS DATE) AS dia, "
        "SUM(CASE WHEN c.estado <> 'CANCELADA' THEN 1 ELSE 0 END) AS citas, "
        "SUM(CASE WHEN c.estado = 'CANCELADA' THEN 1 ELSE 0 END) AS canceladas "
        "FROM dbo.cita c JOIN dbo.franja f ON f.id_franja = c.id_franja "
        "WHERE CAST(f.inicio AS DATE) BETWEEN ? AND ? GROUP BY CAST(f.inicio AS DATE)", (desde, hasta))
    pagos = fetch_all(
        "SELECT CAST(f.inicio AS DATE) AS dia, "
        "SUM(CASE WHEN p.estado = 'APROBADO' THEN p.monto ELSE 0 END) AS ingresos, "
        "SUM(CASE WHEN p.estado = 'APROBADO' THEN 1 ELSE 0 END) AS aprobados, "
        "SUM(CASE WHEN p.estado = 'RECHAZADO' THEN 1 ELSE 0 END) AS rechazados, "
        "SUM(CASE WHEN p.estado = 'PENDIENTE' THEN 1 ELSE 0 END) AS pendientes "
        "FROM dbo.pago p JOIN dbo.solicitud s ON s.id_solicitud = p.id_solicitud "
        "JOIN dbo.cita c ON c.id_cita = s.id_cita JOIN dbo.franja f ON f.id_franja = c.id_franja "
        "WHERE CAST(f.inicio AS DATE) BETWEEN ? AND ? GROUP BY CAST(f.inicio AS DATE)", (desde, hasta))
    dias: dict[str, dict] = {}
    base = {"citas": 0, "canceladas": 0, "ingresos": 0.0, "aprobados": 0, "rechazados": 0, "pendientes": 0}
    for fila in citas + pagos:
        d = dias.setdefault(fila["dia"], {"dia": fila["dia"], **base})
        d.update({k: v for k, v in fila.items() if k != "dia"})
    lista = [dias[k] for k in sorted(dias)]
    return {
        "desde": desde.isoformat(), "hasta": hasta.isoformat(), "dias": lista,
        "total_citas": sum(d["citas"] for d in lista), "total_canceladas": sum(d["canceladas"] for d in lista),
        "ingresos_aprobados": round(sum(d["ingresos"] for d in lista), 2),
        "pagos_aprobados": sum(d["aprobados"] for d in lista), "pagos_rechazados": sum(d["rechazados"] for d in lista),
        "pagos_pendientes": sum(d["pendientes"] for d in lista),
    }


@bp.get("/administrativo")
@requiere_permiso("reporte:administrativo")
def administrativo():
    return jsonify(resumen(*_rango()))


@bp.get("/administrativo.pdf")
@requiere_permiso("reporte:administrativo")
def administrativo_pdf():
    datos = resumen(*_rango())
    return Response(informes.pdf_administrativo(datos), mimetype="application/pdf",
                    headers={"Content-Disposition": f'attachment; filename="resumen-{datos["desde"]}-{datos["hasta"]}.pdf"'})
