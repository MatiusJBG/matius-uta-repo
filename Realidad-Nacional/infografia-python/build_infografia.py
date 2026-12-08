from pathlib import Path
from xml.sax.saxutils import escape

from reportlab.lib import colors
from reportlab.lib.pagesizes import A3
from reportlab.lib.styles import ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas
from reportlab.platypus import Paragraph


ROOT = Path(__file__).resolve().parent.parent
PDF = ROOT / "output" / "pdf" / "Infografia_ordenamiento_territorial_y_cambio_climatico.pdf"
ART = ROOT / "output" / "assets" / "andes_territorio_infografia.png"

PAGE_W, PAGE_H = A3
M = 42
GAP = 16

NAVY = colors.HexColor("#123446")
INK = colors.HexColor("#213B43")
MUTED = colors.HexColor("#61777A")
TEAL = colors.HexColor("#167E78")
SAGE = colors.HexColor("#DCEAE2")
PALE = colors.HexColor("#F5F4EC")
WHITE = colors.white
GOLD = colors.HexColor("#D9A84E")
LINE = colors.HexColor("#D9E2DC")

pdfmetrics.registerFont(TTFont("Arial", r"C:\Windows\Fonts\arial.ttf"))
pdfmetrics.registerFont(TTFont("Arial-Bold", r"C:\Windows\Fonts\arialbd.ttf"))
pdfmetrics.registerFontFamily("Arial", normal="Arial", bold="Arial-Bold", italic="Arial", boldItalic="Arial-Bold")


def style(name, size, leading, color=INK, font="Arial", **kw):
    return ParagraphStyle(name, fontName=font, fontSize=size, leading=leading, textColor=color, **kw)


BODY = style("body", 13, 17, INK, spaceAfter=2)
BODY_SMALL = style("bodySmall", 12.5, 16, INK)
CARD_TITLE = style("cardTitle", 16, 19, NAVY, "Arial-Bold")
LABEL = style("label", 12, 15, TEAL, "Arial-Bold", uppercase=True, charSpace=0.7)
META = style("meta", 12.5, 17, INK)


def para(c, text, x, top, width, pstyle=BODY, max_height=None):
    p = Paragraph(text, pstyle)
    _, h = p.wrap(width, PAGE_H)
    if max_height is not None and h > max_height + 0.5:
        raise ValueError(f"Text overflow ({h:.1f}>{max_height:.1f}): {text[:80]}")
    p.drawOn(c, x, top - h)
    return h


def card(c, x, top, w, h, fill=WHITE, border=LINE, radius=15):
    c.setFillColor(fill)
    c.setStrokeColor(border)
    c.setLineWidth(0.8)
    c.roundRect(x, top - h, w, h, radius, fill=1, stroke=1)


def section_header(c, x, top, num, title):
    c.setFillColor(TEAL)
    c.circle(x + 12, top - 12, 12, fill=1, stroke=0)
    c.setFillColor(WHITE)
    c.setFont("Arial-Bold", 12)
    c.drawCentredString(x + 12, top - 16, num)
    para(c, escape(title), x + 33, top, 490, CARD_TITLE)


def icon(c, kind, cx, cy, s=1.0, color=TEAL):
    c.saveState()
    c.setStrokeColor(color)
    c.setFillColor(color)
    c.setLineWidth(2.1 * s)
    if kind == "cloud":
        c.circle(cx - 10*s, cy, 9*s, fill=0, stroke=1)
        c.circle(cx, cy + 6*s, 12*s, fill=0, stroke=1)
        c.circle(cx + 12*s, cy, 8*s, fill=0, stroke=1)
        c.line(cx - 17*s, cy - 7*s, cx + 17*s, cy - 7*s)
        for xx in (-9, 1, 11):
            c.line(cx + xx*s, cy - 13*s, cx + (xx-3)*s, cy - 20*s)
    elif kind == "layers":
        for yy in (9, 0, -9):
            p = c.beginPath(); p.moveTo(cx-19*s, cy+yy*s); p.lineTo(cx, cy+(yy+9)*s); p.lineTo(cx+19*s, cy+yy*s); p.lineTo(cx, cy+(yy-9)*s); p.close()
            c.drawPath(p, fill=0, stroke=1)
    elif kind == "pin":
        c.circle(cx, cy+5*s, 13*s, fill=0, stroke=1)
        p = c.beginPath(); p.moveTo(cx-9*s, cy-4*s); p.lineTo(cx, cy-22*s); p.lineTo(cx+9*s, cy-4*s); c.drawPath(p, fill=0, stroke=1)
        c.circle(cx, cy+5*s, 4*s, fill=0, stroke=1)
    elif kind == "sensor":
        c.roundRect(cx-7*s, cy-4*s, 14*s, 18*s, 3*s, fill=0, stroke=1)
        c.line(cx, cy-4*s, cx, cy-20*s)
        c.line(cx-10*s, cy-20*s, cx+10*s, cy-20*s)
        c.arc(cx-19*s, cy+3*s, cx+19*s, cy+32*s, 40, 100)
        c.arc(cx-28*s, cy-4*s, cx+28*s, cy+40*s, 38, 104)
    elif kind == "check":
        c.circle(cx, cy, 18*s, fill=0, stroke=1)
        c.line(cx-9*s, cy, cx-2*s, cy-7*s)
        c.line(cx-2*s, cy-7*s, cx+10*s, cy+9*s)
    c.restoreState()


def footer(c, page):
    c.setStrokeColor(LINE)
    c.line(M, 33, PAGE_W-M, 33)
    c.setFillColor(MUTED)
    c.setFont("Arial", 12)
    c.drawString(M, 18, "ORDENAMIENTO TERRITORIAL  ·  ECUADOR  ·  2025")
    c.drawRightString(PAGE_W-M, 18, f"{page} / 2")


def body_text(text):
    return escape(text)


def page_one(c):
    c.setFillColor(PALE)
    c.rect(0, 0, PAGE_W, PAGE_H, fill=1, stroke=0)

    # Full-width generated landscape illustration, with title placed in its open sky.
    hero_top = PAGE_H - 34
    hero_h = 236
    c.drawImage(str(ART), M, hero_top-hero_h, width=PAGE_W-2*M, height=hero_h, preserveAspectRatio=False, mask="auto")
    c.setFillColor(colors.Color(1, 1, 1, alpha=0.68))
    c.roundRect(M+20, hero_top-hero_h+23, 402, 188, 14, fill=1, stroke=0)
    c.setFillColor(TEAL)
    c.setFont("Arial-Bold", 12)
    c.drawString(M+39, hero_top-52, "POLÍTICAS PÚBLICAS  ·  RESILIENCIA CLIMÁTICA")
    c.setFillColor(NAVY)
    c.setFont("Arial-Bold", 28)
    c.drawString(M+39, hero_top-91, "Ordenamiento territorial")
    c.drawString(M+39, hero_top-125, "y cambio climático")
    c.setFillColor(INK)
    c.setFont("Arial", 14)
    c.drawString(M+39, hero_top-153, "Diseño de políticas públicas y su efectividad en Ecuador")
    c.setFillColor(MUTED)
    c.setFont("Arial", 12)
    c.drawString(M+39, hero_top-181, "Barros-Esquivel · Granda · Aldeán  |  Letras Verdes, 2025")

    content_top = hero_top - hero_h - 16

    # 1. Identification
    h = 70
    card(c, M, content_top, PAGE_W-2*M, h)
    section_header(c, M+16, content_top-13, "1", "Identificación del paper")
    para(c, "Barros-Esquivel · Granda · Aldeán  |  2025  |  Letras Verdes, n.º 38", M+50, content_top-42, PAGE_W-2*M-68, META, h-48)

    row_top = content_top - h - 13
    col_w = (PAGE_W-2*M-GAP)/2
    row_h = 175
    # 2. Problem
    card(c, M, row_top, col_w, row_h)
    section_header(c, M+16, row_top-13, "2", "Problema")
    para(c, "Integración climática insuficiente → metas de adaptación y mitigación sin herramientas.", M+20, row_top-55, col_w-91, style("problemShort", 15, 20, INK), 60)
    icon(c, "cloud", M+col_w-57, row_top-103, 1.75, TEAL)
    # 3. Territorial planning
    x3 = M+col_w+GAP
    card(c, x3, row_top, col_w, row_h)
    section_header(c, x3+16, row_top-13, "3", "Planificación territorial")
    para(c, "Suelo + clima → comunidades protegidas y desarrollo sostenible.", x3+20, row_top-55, col_w-95, style("planShort", 15, 20, INK), 60)
    icon(c, "layers", x3+col_w-61, row_top-101, 1.6, GOLD)

    # 4. Instruments
    inst_top = row_top-row_h-13
    inst_h = 190
    card(c, M, inst_top, PAGE_W-2*M, inst_h, fill=colors.HexColor("#EFF4EF"))
    section_header(c, M+16, inst_top-13, "4", "Políticas e instrumentos")
    para(c, "Tres escalas para llevar la política nacional al territorio", M+20, inst_top-43, PAGE_W-2*M-40, BODY)
    band_top = inst_top-72
    band_gap = 12
    band_w = (PAGE_W-2*M-40-2*band_gap)/3
    bands = [
        ("MACRO", "Constitución + COOTAD"),
        ("MESO", "LOOTUGS + Código Orgánico<br/>del Ambiente + PND"),
        ("MICRO", "Normas técnicas + PDOT<br/>locales"),
    ]
    for i, (lab, detail) in enumerate(bands):
        bx = M+20+i*(band_w+band_gap)
        card(c, bx, band_top, band_w, 99, fill=WHITE, radius=11)
        c.setFillColor(TEAL if i != 1 else GOLD)
        c.roundRect(bx+12, band_top-28, 58, 21, 9, fill=1, stroke=0)
        c.setFillColor(WHITE)
        c.setFont("Arial-Bold", 12)
        c.drawCentredString(bx+41, band_top-22, lab)
        para(c, detail, bx+14, band_top-42, band_w-28, style("band"+lab, 13, 16, INK), 43)
        # Simple pictograms keep the policy ladder visual and scannable.
        icon(c, "layers", bx+band_w-31, band_top-80, 0.52, GOLD if i == 1 else TEAL)

    # 5. Findings: three large metrics
    stats_top = inst_top-inst_h-13
    stats_h = stats_top-103
    card(c, M, stats_top, PAGE_W-2*M, stats_h)
    section_header(c, M+16, stats_top-13, "5", "Hallazgos principales")
    metric_top = stats_top-48
    metric_gap = 14
    metric_w = (PAGE_W-2*M-40-2*metric_gap)/3
    metrics = [
        ("63%", "de variables climáticas incorporadas, en promedio, en PDOT provinciales."),
        ("4%", "de instrumentos considera necesidades diferenciadas de mujeres y hombres."),
        ("79%", "de PDOT busca fondos climáticos; faltan proyectos concretos."),
    ]
    for i, (num, txt) in enumerate(metrics):
        bx = M+20+i*(metric_w+metric_gap)
        card(c, bx, metric_top, metric_w, stats_h-74, fill=colors.HexColor("#F4F8F5"), radius=12)
        c.setFillColor(TEAL if i == 0 else (GOLD if i == 1 else NAVY))
        c.setFont("Arial-Bold", 40)
        c.drawString(bx+17, metric_top-58, num)
        para(c, body_text(txt), bx+17, metric_top-75, metric_w-34, style("metric"+str(i), 14, 18, INK), stats_h-108)
        c.setFillColor(LINE); c.roundRect(bx+17, metric_top-155, metric_w-34, 9, 4, fill=1, stroke=0)
        c.setFillColor(TEAL if i == 0 else (GOLD if i == 1 else NAVY))
        c.roundRect(bx+17, metric_top-155, (metric_w-34)*int(num[:-1])/100, 9, 4, fill=1, stroke=0)
    footer(c, 1)
    c.showPage()


def page_two(c):
    c.setFillColor(PALE)
    c.rect(0, 0, PAGE_W, PAGE_H, fill=1, stroke=0)

    top = PAGE_H-38
    c.setFillColor(TEAL)
    c.setFont("Arial-Bold", 12)
    c.drawString(M, top, "DEL DIAGNÓSTICO A LA ACCIÓN LOCAL")
    c.setFillColor(NAVY)
    c.setFont("Arial-Bold", 27)
    c.drawString(M, top-38, "¿Cómo convertir la planificación en resiliencia?")
    c.setStrokeColor(GOLD); c.setLineWidth(3); c.line(M, top-53, M+105, top-53)

    # 6. Critical analysis
    y = top-72
    h6 = 132
    card(c, M, y, PAGE_W-2*M, h6)
    section_header(c, M+16, y-13, "6", "Análisis crítico")
    para(c, "Vacíos regulatorios y baja calibración técnica frenan la coordinación clima-ambiente-riesgos.", M+20, y-49, PAGE_W-2*M-150, style("analysisShort", 15, 20, INK), 50)
    # Objectives and tools should lead to action: show the missing link visually.
    flow_y = y-101
    flow = [("OBJETIVOS", M+24), ("INSTRUMENTOS", M+255), ("ACCIÓN LOCAL", M+520)]
    for label, xx in flow:
        c.setFillColor(colors.HexColor("#E8F1EA")); c.roundRect(xx, flow_y-16, 152, 27, 13, fill=1, stroke=0)
        c.setFillColor(TEAL); c.setFont("Arial-Bold", 12); c.drawCentredString(xx+76, flow_y-7, label)
    c.setFillColor(GOLD); c.setFont("Arial-Bold", 19); c.drawString(M+196, flow_y-11, "→")
    c.drawString(M+462, flow_y-11, "→")

    # 7 and 8: applied proposal pair
    pair_top = y-h6-15
    pair_h = 410
    col_w = (PAGE_W-2*M-GAP)/2
    x7 = M
    x8 = M+col_w+GAP
    for xx in (x7, x8):
        card(c, xx, pair_top, col_w, pair_h)

    section_header(c, x7+16, pair_top-13, "7", "Aplicación territorial · Ambato")
    c.drawImage(str(ROOT / "output" / "assets" / "ambato_reserva_hidrica.png"), x7+16, pair_top-264, width=col_w-32, height=191, preserveAspectRatio=False, mask="auto")
    para(c, "Lluvias extremas + sequías → reservar agua para páramos y agricultura.", x7+22, pair_top-278, col_w-44, style("ambatoShort", 14, 18, INK), 56)
    para(c, "Acción: micro-reservorios para proteger cultivos y familias.", x7+22, pair_top-343, col_w-44, style("ambatoAction", 14, 18, INK), 42)
    c.setFillColor(TEAL); c.setFont("Arial-Bold", 12); c.drawString(x7+22, pair_top-392, "PROPUESTA ACADÉMICA")

    section_header(c, x8+16, pair_top-13, "8", "Aporte desde el software")
    c.drawImage(str(ROOT / "output" / "assets" / "sig_iot_agricultura.png"), x8+16, pair_top-264, width=col_w-32, height=191, preserveAspectRatio=False, mask="auto")
    para(c, "SIG + IoT miden humedad del suelo y caudales en tiempo real.", x8+22, pair_top-278, col_w-44, style("sigShort", 14, 18, INK), 56)
    para(c, "Alertas tempranas · riego eficiente · zonas vulnerables.", x8+22, pair_top-343, col_w-44, style("iotShort", 14, 18, INK), 42)
    c.setFillColor(TEAL); c.setFont("Arial-Bold", 12); c.drawString(x8+22, pair_top-392, "PROPUESTA TECNOLÓGICA")

    # 9. Conclusion
    con_top = pair_top-pair_h-15
    con_h = 152
    card(c, M, con_top, PAGE_W-2*M, con_h, fill=NAVY, border=NAVY)
    section_header(c, M+16, con_top-13, "9", "Conclusión")
    # Retint the header for contrast on dark panel.
    c.setFillColor(WHITE)
    c.setFont("Arial-Bold", 16)
    c.drawString(M+65, con_top-31, "Conclusión")
    c.setFillColor(GOLD)
    c.setFont("Arial-Bold", 45)
    c.drawString(M+24, con_top-104, "“")
    conclusion = "Metas nacionales → acciones locales calibradas → resiliencia y protección ciudadana."
    para(c, body_text(conclusion), M+82, con_top-60, PAGE_W-2*M-112, style("conclusion", 17, 24, WHITE), con_h-76)

    # Bibliographic reference
    ref_top = con_top-con_h-14
    ref_h = ref_top-72
    card(c, M, ref_top, PAGE_W-2*M, ref_h, fill=colors.HexColor("#EAF0EB"))
    para(c, "REFERENCIA BIBLIOGRÁFICA", M+20, ref_top-15, PAGE_W-2*M-40, LABEL)
    ref = "Barros-Esquivel, K., Granda, G., &amp; Aldeán, W. (2025). <i>Ordenamiento territorial y cambio climático: diseño de políticas públicas y su efectividad en Ecuador.</i> Letras Verdes, 38, 45-67. DOI: 10.17141/letrasverdes.38.2025.6393."
    para(c, ref, M+20, ref_top-41, PAGE_W-2*M-40, style("reference", 12.5, 16, INK), ref_h-48)
    c.setFillColor(MUTED); c.setFont("Arial", 11.5)
    c.setFont("Arial", 12)
    c.drawString(M+20, ref_top-ref_h+13, "Ambato y SIG-IoT: propuestas académicas; no son hallazgos del artículo.")

    footer(c, 2)
    c.showPage()


def main():
    PDF.parent.mkdir(parents=True, exist_ok=True)
    c = canvas.Canvas(str(PDF), pagesize=A3, pageCompression=1)
    c.setTitle("Ordenamiento territorial y cambio climático: Ecuador")
    c.setAuthor("Infografía académica basada en Barros-Esquivel, Granda y Aldeán (2025)")
    page_one(c)
    page_two(c)
    c.save()
    print(PDF)


if __name__ == "__main__":
    main()
