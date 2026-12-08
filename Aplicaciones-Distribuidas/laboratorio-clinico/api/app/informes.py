"""Generacion de informes en PDF con reportlab."""
import datetime as dt
import io
from xml.sax.saxutils import escape

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet
from reportlab.lib.units import cm
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, Table, TableStyle

AZUL = colors.HexColor("#2F5597")
_estilos = getSampleStyleSheet()


def _p(texto, estilo="BodyText"):
    return Paragraph(escape(str(texto if texto is not None else "")), _estilos[estilo])


def _tabla(filas, anchos, cabecera=True):
    t = Table(filas, colWidths=anchos, repeatRows=1 if cabecera else 0)
    estilo = [("GRID", (0, 0), (-1, -1), 0.4, colors.HexColor("#BFBFBF")), ("VALIGN", (0, 0), (-1, -1), "TOP"),
              ("FONTSIZE", (0, 0), (-1, -1), 9)]
    if cabecera:
        estilo += [("BACKGROUND", (0, 0), (-1, 0), AZUL), ("TEXTCOLOR", (0, 0), (-1, 0), colors.white)]
    t.setStyle(TableStyle(estilo))
    return t


def _documento(titulo, contenido) -> bytes:
    buf = io.BytesIO()
    doc = SimpleDocTemplate(buf, pagesize=A4, title=titulo, leftMargin=2 * cm, rightMargin=2 * cm,
                            topMargin=2 * cm, bottomMargin=2 * cm)
    pie = f"Generado el {dt.datetime.now().strftime('%Y-%m-%d %H:%M')}. Laboratorio Clinico."

    def _pie(canvas, _doc):
        canvas.saveState()
        canvas.setFont("Helvetica", 8)
        canvas.drawString(2 * cm, 1.2 * cm, pie)
        canvas.drawRightString(A4[0] - 2 * cm, 1.2 * cm, f"Pagina {_doc.page}")
        canvas.restoreState()

    doc.build(contenido, onFirstPage=_pie, onLaterPages=_pie)
    return buf.getvalue()


def _rango(e) -> str:
    minimo, maximo = e.get("valor_referencia_min"), e.get("valor_referencia_max")
    if minimo is None and maximo is None:
        return ""
    return f"{'' if minimo is None else minimo:g} a {'' if maximo is None else maximo:g}" if minimo is not None and maximo is not None \
        else (f">= {minimo:g}" if maximo is None else f"<= {maximo:g}")


def pdf_resultados(d: dict) -> bytes:
    contenido = [_p("Informe de resultados", "Title"),
                 _tabla([[_p("Solicitud"), _p(d["codigo"])], [_p("Paciente"), _p(d["paciente"])],
                         [_p("Medico tratante"), _p(d["medico"])], [_p("Estado"), _p(d["estado"])]],
                        [4 * cm, 13 * cm], cabecera=False), Spacer(1, 0.5 * cm), _p("Resultados", "Heading2")]
    filas = [["Examen", "Resultado", "Unidad", "Referencia", "Estado"]]
    for e in d["resultados"]:
        valor = e["valor_numerico"] if e["valor_numerico"] is not None else e["valor_texto"]
        if e["fecha_registro"] is None:
            estado = "Pendiente"
        elif e["fuera_de_rango"] is True:
            estado = "FUERA DE RANGO"
        elif e["fuera_de_rango"] is False:
            estado = "Normal"
        else:
            estado = ""
        filas.append([_p(e["examen"]), _p("" if valor is None else f"{valor:g}" if isinstance(valor, (int, float)) else valor),
                      _p(e["unidad"] or ""), _p(_rango(e)), _p(estado)])
    contenido.append(_tabla(filas, [4.6 * cm, 2.6 * cm, 2 * cm, 3.4 * cm, 4.4 * cm]))
    if d["observaciones"]:
        contenido += [Spacer(1, 0.4 * cm), _p("Observaciones del medico", "Heading2")]
        contenido += [_p(f"{o['fecha'][:10]}: {o['texto']}") for o in d["observaciones"]]
    if d["tratamientos"]:
        contenido += [Spacer(1, 0.4 * cm), _p("Tratamiento", "Heading2")]
        for t in d["tratamientos"]:
            contenido += [_p(f"Diagnostico: {t['diagnostico']}"), _p(f"Indicaciones: {t['indicaciones']}"),
                          _p(f"Desde {t['fecha_inicio']}" + (f" hasta {t['fecha_fin']}" if t["fecha_fin"] else "")
                             + f" ({t['estado']})")]
    return _documento(f"Informe {d['codigo']}", contenido)


def pdf_administrativo(r: dict) -> bytes:
    contenido = [_p("Resumen administrativo", "Title"), _p(f"Periodo: {r['desde']} a {r['hasta']}"), Spacer(1, 0.4 * cm),
                 _tabla([["Indicador", "Valor"],
                         [_p("Citas vigentes"), _p(r["total_citas"])], [_p("Citas canceladas"), _p(r["total_canceladas"])],
                         [_p("Ingresos aprobados (USD)"), _p(f"{r['ingresos_aprobados']:.2f}")],
                         [_p("Pagos aprobados"), _p(r["pagos_aprobados"])], [_p("Pagos rechazados"), _p(r["pagos_rechazados"])],
                         [_p("Pagos pendientes"), _p(r["pagos_pendientes"])]], [9 * cm, 5 * cm]),
                 Spacer(1, 0.5 * cm), _p("Detalle por dia", "Heading2")]
    filas = [["Dia", "Citas", "Canceladas", "Ingresos (USD)", "Aprobados", "Rechazados"]]
    filas += [[_p(d["dia"]), _p(d["citas"]), _p(d["canceladas"]), _p(f"{d['ingresos']:.2f}"), _p(d["aprobados"]),
               _p(d["rechazados"])] for d in r["dias"][:200]]
    contenido.append(_tabla(filas, [3 * cm, 2 * cm, 2.5 * cm, 3.5 * cm, 2.5 * cm, 2.5 * cm]))
    if len(r["dias"]) > 200:
        contenido.append(_p(f"Se muestran los primeros 200 dias de {len(r['dias'])}."))
    return _documento("Resumen administrativo", contenido)
