# -*- coding: utf-8 -*-
"""
Genera el documento Word ejecutivo y técnico completo:
  Informe_Arquitectura_BI_AdventureWorks.docx
Incluye gráficas generadas con matplotlib desde los resultados reales verificados,
diagrama del Modelo Estrella 1:N, scripts SQL completos, diccionario DAX completo
(39 medidas) y evidencia empírica de RLS.
"""
import os
import re
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.patches as patches
import numpy as np

from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn

WORKSPACE = r"c:\Users\Matius\Desktop\Universidad\SSD"
CHART_DIR = os.path.join(WORKSPACE, "scripts", "_doc_charts")
os.makedirs(CHART_DIR, exist_ok=True)

OUT_DOCX = os.path.join(WORKSPACE, "Informe_Arquitectura_BI_AdventureWorks.docx")

# ==============================================================================
# 1. Generación de Gráficas de Alta Resolución (300 DPI)
# ==============================================================================
plt.rcParams["font.family"] = "DejaVu Sans"

# --- Gráfica 1: Ingresos Netos vs Margen Operativo % + Categoría x Canal ---
fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(11.5, 4.3), dpi=300)
fig.patch.set_facecolor("white")

years = ["2022", "2023", "2024", "2025 (H1)"]
net_sales_m = [14.561, 31.605, 43.672, 20.009]
op_margin_pct = [10.74, 6.38, 6.72, 14.30]

bars = ax1.bar(years, net_sales_m, width=0.52, color="#118DFF", alpha=0.88, label="Ingresos Netos ($M)")
ax1.set_ylabel("Ingresos Netos (Millones USD)", color="#0F2942", fontsize=9.5, fontweight="bold")
ax1.set_ylim(0, 52)
ax1.grid(axis="y", linestyle="--", alpha=0.35)
ax1.set_title("Crecimiento de Ingresos vs Caída de Margen Operativo", fontsize=10.5, fontweight="bold", color="#0F2942", pad=10)
for b, val in zip(bars, net_sales_m):
    ax1.text(b.get_x() + b.get_width()/2, val + 1.0, f"${val:.1f}M", ha="center", va="bottom", fontsize=8.5, fontweight="bold", color="#0F2942")

ax1_t = ax1.twinx()
ax1_t.plot(years, op_margin_pct, color="#DC2626", marker="o", linewidth=2.6, markersize=7, label="Margen Operativo %")
ax1_t.set_ylabel("Margen Operativo (%)", color="#DC2626", fontsize=9.5, fontweight="bold")
ax1_t.set_ylim(0, 18)
for x_i, m_val in enumerate(op_margin_pct):
    offset = 0.8 if x_i != 2 else 0.9
    ax1_t.text(x_i, m_val + offset, f"{m_val:.2f}%", ha="center", va="bottom", fontsize=8.5, fontweight="bold", color="#DC2626")

lines1, labels1 = ax1.get_legend_handles_labels()
lines2, labels2 = ax1_t.get_legend_handles_labels()
ax1.legend(lines1 + lines2, labels1 + labels2, loc="upper left", fontsize=8, frameon=True)

# Subplot 2: Margen Operativo % por Categoría y Canal
cats = ["Bicicletas\n(B2B)", "Componentes\n(B2B)", "Ropa\n(B2B)", "Accesorios\n(B2B)", "Ropa\n(Online)", "Bicicletas\n(Online)", "Accesorios\n(Online)"]
margins = [-4.53, 5.69, 10.10, 31.25, 37.65, 38.13, 60.10]
colors = ["#DC2626" if v < 0 else ("#D97706" if v < 12 else "#0D9488") for v in margins]
y_pos = np.arange(len(cats))
hb = ax2.barh(y_pos, margins, color=colors, height=0.6)
ax2.axvline(0, color="#334155", linewidth=1)
ax2.set_yticks(y_pos)
ax2.set_yticklabels(cats, fontsize=8.5)
ax2.set_xlabel("Margen Operativo (%)", fontsize=9.5, fontweight="bold", color="#0F2942")
ax2.set_xlim(-14, 72)
ax2.grid(axis="x", linestyle="--", alpha=0.35)
ax2.set_title("Margen Operativo % por Categoría y Canal", fontsize=10.5, fontweight="bold", color="#0F2942", pad=10)
for b, v in zip(hb, margins):
    xpos = v + 1.5 if v >= 0 else v - 1.5
    ha = "left" if v >= 0 else "right"
    ax2.text(xpos, b.get_y() + b.get_height()/2, f"{v:.2f}%", va="center", ha=ha, fontsize=8.5, fontweight="bold", color="#0F2942")

plt.tight_layout(pad=1.6)
chart1_path = os.path.join(CHART_DIR, "fig1_margen_storytelling.png")
plt.savefig(chart1_path, dpi=300)
plt.close()

# --- Gráfica 2: Diagrama del Modelo Estrella 1:N Unidireccional ---
fig, ax = plt.subplots(figsize=(10.5, 5.8), dpi=300)
fig.patch.set_facecolor("white")
ax.set_xlim(0, 100)
ax.set_ylim(0, 62)
ax.axis("off")

def draw_table_box(x, y, w, h, title, subtitle, fill, border, title_color="white"):
    rect = patches.FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.6,rounding_size=1.2", facecolor=fill, edgecolor=border, linewidth=1.6)
    ax.add_patch(rect)
    hdr = patches.FancyBboxPatch((x, y + h - 4.2), w, 4.2, boxstyle="round,pad=0.6,rounding_size=1.0", facecolor=border, edgecolor=border, linewidth=1)
    ax.add_patch(hdr)
    ax.text(x + w/2, y + h - 2.1, title, ha="center", va="center", fontsize=8.8, fontweight="bold", color=title_color)
    ax.text(x + w/2, y + (h - 4.2)/2, subtitle, ha="center", va="center", fontsize=7.3, color="#1E293B", linespacing=1.3)

# Dimensiones izquierda/arriba/abajo
draw_table_box(3,  45, 22, 13, "DimDate (1,461)", "PK: DateKey\nFullDate, CalendarYear\nYearMonth, FiscalYearCode\nQuotaPeriodLabel", "#EFF6FF", "#1D4ED8")
draw_table_box(3,  25, 22, 13, "DimProduct (504)", "PK: ProductKey\nCategoryName, Subcategory\nProductLineName (sin NULL)\nCurrentStandardCost", "#EFF6FF", "#1D4ED8")
draw_table_box(3,   5, 22, 13, "DimCustomer (19,185)", "PK: CustomerKey\nCustomerType (701 B2B)\nBusinessType, Specialty\nAssignedTerritoryGroup", "#EFF6FF", "#1D4ED8")

draw_table_box(38, 47, 24, 12, "DimSalesPerson (18)", "PK: SalesPersonKey (-1 Online)\nSalesPersonName, LoginID\nEmailAddress (RLS Dinámico)\nAssignedTerritoryGroup", "#ECFDF5", "#047857")
draw_table_box(73, 45, 24, 13, "DimTerritory (14)", "PK: TerritoryKey (-10/-20/-30)\nTerritoryName\nCountryRegionCode\nTerritoryGroup (RLS Región)", "#ECFDF5", "#047857")

draw_table_box(38,  4, 24, 11, "DimChannel (2)", "PK: ChannelKey\n1: Corporativo B2B\n2: Online B2C", "#EFF6FF", "#1D4ED8")
draw_table_box(73,  4, 24, 12, "DimSpecialOffer (16)", "PK: PromotionKey\nOfferDescription, OfferType\nDiscountPct, IsDiscountApplied", "#EFF6FF", "#1D4ED8")

# Tablas de Hechos centro
draw_table_box(37, 23, 26, 17, "FactSales (121,317)", "PK: SalesOrderDetailID\nFK: OrderDateKey, ProductKey,\nCustomerKey, SalesPersonKey,\nTerritoryKey, ChannelKey, PromotionKey\nNetSales, COGS, Freight, OperatingProfit", "#FFF7ED", "#C2410C")
draw_table_box(73, 24, 24, 14, "FactSalesQuota (163)", "PK: QuotaKey\nFK: QuotaDateKey, SalesPersonKey,\nTerritoryKey\nPeriodStart/End, SalesQuota", "#FFF7ED", "#C2410C")

# Desconectadas / Medidas
draw_table_box(3,  -0.5, 0, 0, "", "", "white", "white") # no-op
# Flechas 1:N unidireccionales (Dim -> Fact)
arrows = [
    ((25.5, 50), (36.5, 36), "1:N ->"),
    ((25.5, 31.5), (36.5, 31.5), "1:N ->"),
    ((25.5, 12), (36.5, 26), "1:N ->"),
    ((50, 46.5), (50, 40.8), "1:N ->"),
    ((72.5, 49), (63.5, 37), "1:N ->"),
    ((50, 15.8), (50, 22.3), "1:N ->"),
    ((72.5, 11), (63.5, 25), "1:N ->"),
    # Hacia FactSalesQuota
    ((25.5, 53), (72.5, 34), "1:N ->"),
    ((62.5, 51), (72.5, 36), "1:N ->"),
    ((85, 44.5), (85, 38.8), "1:N ->"),
]
for (x1, y1), (x2, y2), lbl in arrows:
    ax.annotate("", xy=(x2, y2), xytext=(x1, y1),
                arrowprops=dict(arrowstyle="-|>", color="#475569", lw=1.4, shrinkA=2, shrinkB=2))

ax.text(50, 60.5, "Esquema Estrella Puro (10 Relaciones Activas 1:N Unidireccionales — Sin Copo de Nieve ni Bidireccionales)",
        ha="center", va="center", fontsize=10, fontweight="bold", color="#0F2942")
ax.text(50, 0.8, "Tablas de soporte sin relación física:  _Medidas (39 medidas DAX con VAR y transición de contexto)   |   DimRiesgoSegmento (5 bandas dinámicas de Churn)",
        ha="center", va="center", fontsize=8, style="italic", color="#475569")

plt.tight_layout(pad=0.6)
chart2_path = os.path.join(CHART_DIR, "fig2_star_schema.png")
plt.savefig(chart2_path, dpi=300)
plt.close()

# --- Gráfica 3: Riesgo de Abandono B2B + Validación RLS ---
fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(11.5, 4.1), dpi=300)
fig.patch.set_facecolor("white")

segs = ["1. Crítico\n(>365d)", "2. Alto\n(181-365d)", "3. Medio\n(121-180d)", "4. Bajo\n(<=120d)", "0. Sin\nCompras"]
stores_cnt = [146, 33, 98, 358, 66]
rev_m = [12.393, 0.907, 17.410, 49.777, 0.0]
seg_colors = ["#DC2626", "#EA580C", "#D97706", "#0D9488", "#94A3B8"]

b1 = ax1.bar(segs, stores_cnt, color=seg_colors, width=0.58)
ax1.set_title("Cartera Corporativa B2B por Riesgo de Abandono (701 Tiendas)", fontsize=10, fontweight="bold", color="#0F2942", pad=10)
ax1.set_ylabel("Número de Tiendas", fontsize=9, fontweight="bold", color="#0F2942")
ax1.set_ylim(0, 420)
ax1.grid(axis="y", linestyle="--", alpha=0.35)
for b, cnt, rm in zip(b1, stores_cnt, rev_m):
    lbl = f"{cnt}\n(${rm:.1f}M)" if rm > 0 else f"{cnt}\n($0)"
    ax1.text(b.get_x() + b.get_width()/2, cnt + 6, lbl, ha="center", va="bottom", fontsize=7.8, fontweight="bold", color="#1E293B")

# Subplot 2: RLS Partition Proof (Lines & Net Revenue)
roles = ["Region_\nNorthAmerica", "Region_\nEurope", "Region_\nPacific", "Ejecutivo\n(michael9)", "Ejecutivo\n(linda3)"]
role_sales = [79.353, 19.838, 10.655, 9.294, 10.367]
role_colors = ["#118DFF", "#12239E", "#0D9488", "#6B007B", "#744EC2"]
b2 = ax2.bar(roles, role_sales, color=role_colors, width=0.55)
ax2.set_title("Comprobación Empírica de RLS (Ingresos Netos Visibles)", fontsize=10, fontweight="bold", color="#0F2942", pad=10)
ax2.set_ylabel("Ingresos Netos Visibles (Millones USD)", fontsize=9, fontweight="bold", color="#0F2942")
ax2.set_ylim(0, 92)
ax2.grid(axis="y", linestyle="--", alpha=0.35)
for b, v in zip(b2, role_sales):
    ax2.text(b.get_x() + b.get_width()/2, v + 1.5, f"${v:.2f}M", ha="center", va="bottom", fontsize=8.2, fontweight="bold", color="#0F2942")

plt.tight_layout(pad=1.5)
chart3_path = os.path.join(CHART_DIR, "fig3_churn_rls.png")
plt.savefig(chart3_path, dpi=300)
plt.close()

# ==============================================================================
# 2. Construcción del Documento Word (.docx)
# ==============================================================================
doc = Document()

# Configurar márgenes estándar ejecutivos (2.0 cm)
for section in doc.sections:
    section.top_margin = Inches(0.75)
    section.bottom_margin = Inches(0.75)
    section.left_margin = Inches(0.8)
    section.right_margin = Inches(0.8)

# Estilos base
normal_style = doc.styles["Normal"]
normal_style.font.name = "Calibri"
normal_style.font.size = Pt(10.5)
normal_style.font.color.rgb = RGBColor(0x1E, 0x29, 0x3B)

NAVY = RGBColor(0x0F, 0x29, 0x42)
BLUE = RGBColor(0x11, 0x8D, 0xFF)
MUTED = RGBColor(0x47, 0x55, 0x69)

def set_cell_bg(cell, hex_color):
    shading = parse_xml(f'<w:shd {nsdecls("w")} w:fill="{hex_color}"/>')
    cell._tc.get_or_add_tcPr().append(shading)

def set_cell_margins(cell, top=80, bottom=80, left=110, right=110):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = OxmlElement('w:tcMar')
    for m, val in [('top', top), ('bottom', bottom), ('left', left), ('right', right)]:
        node = OxmlElement(f'w:{m}')
        node.set(qn('w:w'), str(val))
        node.set(qn('w:type'), 'dxa')
        tcMar.append(node)
    tcPr.append(tcMar)

def add_heading_1(text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(14)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.keep_with_next = True
    run = p.add_run(text)
    run.font.name = "Calibri"
    run.font.size = Pt(15)
    run.font.bold = True
    run.font.color.rgb = NAVY
    # Borde inferior sutil
    pPr = p._p.get_or_add_pPr()
    pBdr = parse_xml(f'<w:pBdr {nsdecls("w")}><w:bottom w:val="single" w:sz="8" w:space="4" w:color="118DFF"/></w:pBdr>')
    pPr.append(pBdr)
    return p

def add_heading_2(text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(10)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.keep_with_next = True
    run = p.add_run(text)
    run.font.name = "Calibri"
    run.font.size = Pt(12)
    run.font.bold = True
    run.font.color.rgb = RGBColor(0x12, 0x23, 0x9E)
    return p

def add_bullet(lead, text):
    p = doc.add_paragraph(style="List Bullet")
    p.paragraph_format.space_after = Pt(3)
    r1 = p.add_run(lead)
    r1.bold = True
    r1.font.color.rgb = NAVY
    r2 = p.add_run(text)
    return p

def add_styled_table(headers, rows, col_widths=None, font_size=9):
    tbl = doc.add_table(rows=1, cols=len(headers))
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl.style = "Table Grid"
    hdr_cells = tbl.rows[0].cells
    for i, h in enumerate(headers):
        set_cell_bg(hdr_cells[i], "0F2942")
        set_cell_margins(hdr_cells[i], 90, 90, 100, 100)
        hdr_cells[i].vertical_alignment = WD_ALIGN_VERTICAL.CENTER
        p = hdr_cells[i].paragraphs[0]
        p.paragraph_format.space_after = Pt(0)
        r = p.add_run(h)
        r.bold = True
        r.font.size = Pt(font_size)
        r.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF)
    for r_idx, row_data in enumerate(rows):
        row_cells = tbl.add_row().cells
        bg = "F8FAFC" if r_idx % 2 == 1 else "FFFFFF"
        for i, val in enumerate(row_data):
            set_cell_bg(row_cells[i], bg)
            set_cell_margins(row_cells[i], 65, 65, 95, 95)
            row_cells[i].vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            p = row_cells[i].paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            r = p.add_run(str(val))
            r.font.size = Pt(font_size)
    if col_widths:
        for row in tbl.rows:
            for i, w in enumerate(col_widths):
                row.cells[i].width = Inches(w)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)
    return tbl

def add_code_block(title, code_text):
    add_heading_2(title)
    tbl = doc.add_table(rows=1, cols=1)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    cell = tbl.cell(0, 0)
    set_cell_bg(cell, "F1F5F9")
    set_cell_margins(cell, 100, 100, 140, 140)
    tcPr = cell._tc.get_or_add_tcPr()
    tcBorders = parse_xml(f'<w:tcBorders {nsdecls("w")}><w:left w:val="single" w:sz="18" w:space="0" w:color="0F2942"/><w:top w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/><w:right w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/><w:bottom w:val="single" w:sz="4" w:space="0" w:color="CBD5E1"/></w:tcBorders>')
    tcPr.append(tcBorders)
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(0)
    p.paragraph_format.line_spacing = 1.05
    r = p.add_run(code_text.strip())
    r.font.name = "Consolas"
    r.font.size = Pt(7.8)
    r.font.color.rgb = RGBColor(0x0F, 0x17, 0x2A)
    doc.add_paragraph().paragraph_format.space_after = Pt(4)

# ==============================================================================
# PORTADA
# ==============================================================================
p_top = doc.add_paragraph()
p_top.paragraph_format.space_before = Pt(36)
r_tag = p_top.add_run("ARQUITECTURA DE INTELIGENCIA DE NEGOCIOS Y SOPORTE DE DECISIONES (SSD)")
r_tag.bold = True
r_tag.font.size = Pt(11)
r_tag.font.color.rgb = BLUE

p_title = doc.add_paragraph()
p_title.paragraph_format.space_before = Pt(8)
p_title.paragraph_format.space_after = Pt(10)
r_title = p_title.add_run("Adventure Works Cycles:\nAuditoría de Rentabilidad Real, Cumplimiento de Cuotas y Proyección de Abandono Corporativo")
r_title.bold = True
r_title.font.size = Pt(22)
r_title.font.color.rgb = NAVY

p_sub = doc.add_paragraph()
p_sub.paragraph_format.space_after = Pt(22)
r_sub = p_sub.add_run("Informe Técnico de Entregables: Scripts SQL (DDL/DML), Modelo Estrella & DAX, Storytelling Ejecutivo y Seguridad RLS en Power BI Desktop.")
r_sub.font.size = Pt(12)
r_sub.font.color.rgb = MUTED

add_styled_table(
    ["Parámetro del Proyecto", "Detalle Técnico Implementado"],
    [
        ["Modalidad / Rol", "Individual — Arquitecto de Business Intelligence (BI)"],
        ["Fuente Transaccional (OLTP)", "SQL Server 2025 (Instancia .\\TABULAR) — Base de datos AdventureWorks2025"],
        ["Data Mart Analítico", "AdventureWorks_BI_DM (Esquema bi: 7 Dimensiones, 2 Tablas de Hechos, 121,317 líneas)"],
        ["Herramienta de Modelado & BI", "Power BI Desktop (.pbip con SemanticModel en TMDL y Reporte PBIR de 4 páginas)"],
        ["Evaluación Cubierta", "Scripts SQL (35%)  |  Modelo Estrella & DAX (35%)  |  Storytelling & RLS (30%)"],
        ["Autor", "Matías Morales"]
    ],
    col_widths=[2.4, 4.4],
    font_size=9.5
)

doc.add_page_break()

# ==============================================================================
# SECCIÓN 1: RESUMEN EJECUTIVO Y DIAGNÓSTICO DE NEGOCIO
# ==============================================================================
add_heading_1("1. Resumen Ejecutivo y Diagnóstico para la Junta Directiva")

p = doc.add_paragraph(
    "La Junta Directiva de Adventure Works Cycles identificó una paradoja crítica: entre 2022 y 2024 los ingresos brutos casi se triplicaron (+201.9%), "
    "pasando de $14.57M a $43.97M; sin embargo, el margen operativo cayó drásticamente de 10.74% (2022) a 6.38% (2023) y 6.72% (2024). "
    "Para diagnosticar las causas reales y habilitar decisiones accionables, se diseñó e implementó un Data Mart estrella en SQL Server conectado a Power BI Desktop."
)

add_styled_table(
    ["Año", "Ingresos Brutos", "Descuentos", "Ingresos Netos", "COGS (Histórico)", "Flete Asignado", "Utilidad Operativa", "Margen Bruto %", "Margen Op. %", "SKUs en Pérdida"],
    [
        ["2022", "$14,565,499", "$4,448", "$14,561,052", "$12,579,881", "$418,008", "$1,563,163", "13.61%", "10.74%", "24 (-$60,956)"],
        ["2023", "$31,791,510", "$186,588", "$31,604,922", "$28,657,050", "$930,888", "$2,016,984", "9.33%", "6.38%", "32 (-$604,828)"],
        ["2024", "$43,971,461", "$299,572", "$43,671,890", "$39,465,108", "$1,273,457", "$2,933,324", "9.63%", "6.72%", "66 (-$1,063,993)"],
        ["2025 (H1)", "$20,045,419", "$36,901", "$20,008,518", "$16,586,562", "$561,037", "$2,860,919", "17.10%", "14.30%", "35 (-$117,377)"],
        ["Total", "$110,373,889", "$527,508", "$109,846,381", "$97,288,601", "$3,183,391", "$9,374,390", "11.43%", "8.53%", "—"]
    ],
    col_widths=[0.6, 0.85, 0.65, 0.85, 0.85, 0.7, 0.85, 0.62, 0.62, 0.85],
    font_size=7.8
)

p_img1 = doc.add_paragraph()
p_img1.alignment = WD_ALIGN_PARAGRAPH.CENTER
p_img1.add_run().add_picture(chart1_path, width=Inches(6.8))

add_heading_2("Conclusiones Ejecutivas del Diagnóstico")
add_bullet("1. El motor de pérdida está en Bicicletas Corporativo B2B: ",
           "Mientras Bicicletas Online B2C generó $28.32M con una utilidad operativa de +$10.80M (+38.13%), Bicicletas B2B facturó $66.33M con una pérdida operativa de -$3.00M (-4.53%). "
           "Esto ocurre por la combinación de precios mayoristas muy por debajo del precio de lista (brecha de $46.89M), incrementos de +16.80% promedio en el costo estándar de bicicletas en ProductCostHistory (28 de 28 ajustes al alza), descuentos de volumen/liquidación ($494.6K) y fletes (~3.05%).")
add_bullet("2. La línea Turismo (Touring) destruye valor neto: ",
           "Al auditar por línea de producto, Montaña (+13.30%, +$5.65M) y Ruta (+6.85%, +$3.31M) son rentables, pero Turismo opera en pérdida neta (-$232,377; -1.45% operativo) al concentrar la mayor tasa de descuento (1.55%).")
add_bullet("3. Repunte de 2025 H1 por cambio de mezcla hacia Online: ",
           "En 2024 y 2025 crecieron las ventas directas Online de Accesorios (60.10% margen operativo) y Bicicletas (38.13%), compensando parcialmente la erosión B2B.")
add_bullet("4. Desalineación entre cuotas B2B y rentabilidad comercial: ",
           "Los 17 ejecutivos alcanzaron entre 79.9% y 93.6% de sus cuotas trimestrales (84.1% global en FY2023–FY2025), pero 16 de 17 cerraron con margen operativo B2B negativo; solo Pamela O Ansman-Wolfe (93.6% cuota) logró margen positivo (+0.73%) manteniendo descuentos bajos (0.44%).")
add_bullet("5. Riesgo crítico de abandono corporativo (B2B): ",
           "De las 701 tiendas B2B únicas, 179 cuentas activas superan los 180 días sin comprar (146 Críticas >365d y 33 Altas 181–365d), poniendo en riesgo $13.30M de facturación histórica ($4.31M anuales proyectados).")

# ==============================================================================
# SECCIÓN 2: COMPONENTE 1 — SCRIPTS SQL (35%)
# ==============================================================================
add_heading_1("2. Scripts SQL (DDL/DML), Control de Duplicados, NULLs y Planes de Ejecución (35%)")

add_heading_2("2.1 Resolución sin Duplicidad de Production.ProductCostHistory")
doc.add_paragraph(
    "En AdventureWorks2025, Production.ProductCostHistory contiene 395 registros históricos para 293 productos (195 activos con EndDate IS NULL y 98 descontinuados con EndDate cerrado). "
    "Una auditoría previa sobre las 121,317 líneas de Sales.SalesOrderDetail reveló dos trampas críticas si se usa un JOIN convencional con BETWEEN e ISNULL(EndDate, '9999-12-31'):"
)
add_bullet("1. Pérdida silenciosa o NULLs en 64 líneas post-EndDate: ",
           "64 líneas de pedido fueron vendidas después de la fecha máxima EndDate del producto (liquidación de stock tras descontinuar). Un INNER JOIN las elimina y un LEFT JOIN deja UnitStandardCost = NULL.")
add_bullet("2. Riesgo de duplicidad y degradación del plan de ejecución: ",
           "El predicado ISNULL(pch.EndDate, '9999-12-31') impide Index Seeks eficientes (no SARGable) y cualquier solapamiento de fechas multiplicaría filas de ventas.")
doc.add_paragraph(
    "Solución implementada: Se construye la tabla temporal #CostIntervals con clave primaria clusterizada (ProductID, EffectiveFrom, EffectiveTo) "
    "calculando los límites mediante ROW_NUMBER() y LEAD(StartDate) OVER (PARTITION BY ProductID ORDER BY StartDate). Así, cada costo cubre el intervalo semiabierto [EffectiveFrom, EffectiveTo) "
    "y la última vigencia se extiende hasta '9999-12-31', garantizando matemáticamente cardinalidad 1:1 máxima (0 duplicados) y cobertura de las 64 líneas post-EndDate, respaldada además por COALESCE(ci.StandardCost, p.StandardCost, 0)."
)

add_heading_2("2.2 Manejo Explícito de Valores NULL y Limpieza de Clientes")
add_styled_table(
    ["Origen con NULL / Anomalía", "Impacto si no se trata", "Tratamiento Implementado en DML"],
    [
        ["SalesOrderHeader.SalesPersonID IS NULL (60,398 líneas Online)", "Rompe FK o excluye ventas Online en análisis", "COALESCE(soh.SalesPersonID, -1) -> Miembro 'Canal Online / Sin Ejecutivo'"],
        ["Product.ProductLine / Class / Style / Category IS NULL (226 SKUs)", "Agrupaciones '(En blanco)' en Power BI", "COALESCE/NULLIF -> 'Sin Línea', 'Sin Clase', 'Sin Categoría', 'Sin Modelo'"],
        ["ProductCostHistory.EndDate IS NULL y 64 líneas post-EndDate", "Costos NULL o pérdida de líneas de venta", "Intervalos semiabiertos con LEAD() + COALESCE(ci.StandardCost, p.StandardCost, 0)"],
        ["SalesPerson.TerritoryID IS NULL en Gerentes (274, 285, 287)", "Cuotas de gerentes quedan fuera de su región", "Mapeo por JobTitle a territorios gerenciales (-10 NA, -20 Pacific, -30 Europe)"],
        ["Sales.Customer con doble fila por StoreID (1,336 filas vs 701 tiendas)", "Doble conteo de tiendas B2B en Churn", "ROW_NUMBER() por StoreID priorizando PersonID IS NOT NULL (701 B2B exactas)"],
        ["SalesOrderHeader.SubTotal = 0 en prorrateo de flete", "Error de división por cero", "COALESCE(soh.Freight * (sod.LineTotal / NULLIF(soh.SubTotal, 0)), 0)"]
    ],
    col_widths=[2.2, 2.0, 2.6],
    font_size=8.5
)

add_heading_2("2.3 Evidencia de Cuadre y Eficiencia de Planes de Ejecución")
doc.add_paragraph(
    "La prueba directa con OUTER APPLY correlacionado sobre 121,317 líneas superaba los 30 segundos y provocaba esperas RESOURCE_SEMAPHORE en consultas pesadas. "
    "Al materializar #CostIntervals indexado durante la carga ETL y crear índices de cobertura NONCLUSTERED con cláusula INCLUDE en AdventureWorks_BI_DM, "
    "la consulta analítica multi-dimensión de 2 años ejecutada en 03_Verify_SQL_Quality_And_Plans.sql obtuvo:"
)
add_styled_table(
    ["Métrica de Verificación (Ejecución Real)", "Resultado Observado"],
    [
        ["Filas OLTP (SalesOrderDetail) vs FactSales", "121,317 vs 121,317  (DuplicateRowCount = 0)"],
        ["Cuadre Monetario Neto (OLTP vs Data Mart)", "$109,846,381.40 vs $109,846,381.43 (0.00003% redondeo decimal)"],
        ["Valores NULL en FKs y métricas críticas de FactSales", "0 NULLs en las 121,317 filas"],
        ["Tiempo de ejecución (2 años × 4 tablas)", "CPU time = 109 ms  |  Elapsed time = 109 ms"],
        ["Lecturas lógicas (STATISTICS IO)", "FactSales: 825  |  DimDate: 11  |  DimProduct: 8  |  DimChannel: 2"],
        ["Derrames a tempdb", "Worktable = 0  |  Workfile = 0 (Sin spills ni memoria excesiva)"]
    ],
    col_widths=[3.2, 3.6],
    font_size=9
)

# Embeber los 3 scripts SQL exactamente desde disco
for fname, title in [
    ("01_DDL_Create_DataMart.sql", "2.4 Script 1 — 01_DDL_Create_DataMart.sql"),
    ("02_DML_Load_DataMart.sql", "2.5 Script 2 — 02_DML_Load_DataMart.sql"),
    ("03_Verify_SQL_Quality_And_Plans.sql", "2.6 Script 3 — 03_Verify_SQL_Quality_And_Plans.sql"),
]:
    with open(os.path.join(WORKSPACE, "sql", fname), "r", encoding="utf-8") as f:
        add_code_block(title, f.read())

# ==============================================================================
# SECCIÓN 3: COMPONENTE 2 — MODELO ESTRELLA & DAX (35%)
# ==============================================================================
add_heading_1("3. Modelo Estrella (1:N Unidireccional), Variables DAX y Transición de Contexto (35%)")

doc.add_paragraph(
    "El modelo semántico en Power BI Desktop sigue un Esquema Estrella puro (constelación de hechos conformada): las 7 dimensiones están completamente desnormalizadas "
    "(eliminando cadenas copo de nieve en Categoría/Subcategoría/Producto y Territorio/Ejecutivo) y se conectan exclusivamente mediante 10 relaciones activas 1:N de dirección única (OneDirection). "
    "Se desactivó AutoDateTime (__PBI_TimeIntelligenceEnabled = 0) para evitar tablas ocultas LocalDateTable y se configuraron ordenamientos cronológicos explícitos (SortByColumn)."
)

p_img2 = doc.add_paragraph()
p_img2.alignment = WD_ALIGN_PARAGRAPH.CENTER
p_img2.add_run().add_picture(chart2_path, width=Inches(6.8))

add_heading_2("3.1 Uso de Variables (VAR) y Transición de Contexto en DAX")
doc.add_paragraph(
    "Todas las métricas analíticas fueron escritas en la tabla dedicada _Medidas utilizando bloques VAR ... RETURN (mejora legibilidad, evita reevaluación de subexpresiones y fija el contexto de evaluación antes de iterar) "
    "y transición de contexto explícita/implícita en iteradores sobre dimensiones:"
)
add_bullet("Transición de contexto explícita (Productos en Pérdida / Ejecutivos Sobre Meta): ",
           "FILTER(VALUES(DimProduct[ProductKey]), VAR _OpProd = CALCULATE([Utilidad Operativa]) RETURN NOT ISBLANK(_OpProd) && _OpProd < 0) "
           "convierte el contexto de fila de cada producto iterado en contexto de filtro sobre FactSales.")
add_bullet("Transición de contexto implícita en agregaciones (Pérdida Operativa Productos Críticos): ",
           "SUMX(VALUES(DimProduct[ProductKey]), VAR _OpProd = [Utilidad Operativa] RETURN IF(_OpProd < 0, _OpProd, 0)) "
           "invoca una medida dentro de SUMX, ejecutando CALCULATE implícito por cada SKU para sumar solo las pérdidas.")
add_bullet("Segmentación Dinámica de Churn B2B con Tabla Desconectada (DimRiesgoSegmento): ",
           "En lugar de congelar el riesgo de abandono en columnas calculadas estáticas, las medidas Tiendas por Segmento Riesgo e Ingresos Históricos por Segmento "
           "iteran VALUES(DimCustomer[CustomerKey]), evalúan dinámicamente [Nivel Riesgo Abandono] mediante transición de contexto y respetan automáticamente los filtros RLS activos.")

# Extraer todas las medidas directamente de _Medidas.tmdl para exactitud 100%
tmdl_path = os.path.join(WORKSPACE, "powerbi", "AdventureWorks_Rentabilidad.SemanticModel", "definition", "tables", "_Medidas.tmdl")
with open(tmdl_path, "r", encoding="utf-8") as f:
    tmdl_txt = f.read()

measure_blocks = re.split(r"\n\tmeasure ", tmdl_txt)[1:]
dax_rows = []
for blk in measure_blocks:
    lines = blk.splitlines()
    header = lines[0].strip()
    if header.endswith(" ="):
        m_name = header[:-2].strip().strip("'")
        expr_lines = []
        for l in lines[1:]:
            if re.match(r"^\t{2}(formatString|displayFolder|lineageTag|annotation|changedProperty|isHidden):", l):
                break
            if l.startswith("\t///"):
                break
            if l.strip():
                expr_lines.append(l[3:] if l.startswith("\t\t\t") else l.lstrip("\t"))
        m_expr = "\n".join(expr_lines).strip()
    elif " = ```" in header:
        m_name = header.split(" = ```")[0].strip().strip("'")
        expr_lines = []
        for l in lines[1:]:
            if l.strip() == "```":
                break
            expr_lines.append(l.lstrip("\t"))
        m_expr = "\n".join(expr_lines).strip()
    elif " = " in header:
        m_name, m_expr = header.split(" = ", 1)
        m_name = m_name.strip().strip("'")
        m_expr = m_expr.strip()
    else:
        continue
    fmt = ""
    folder = ""
    for l in lines:
        ls = l.strip()
        if ls.startswith("formatString:"):
            fmt = ls.replace("formatString:", "").strip()
        elif ls.startswith("displayFolder:"):
            folder = ls.replace("displayFolder:", "").strip()
    dax_rows.append([folder, m_name, fmt, m_expr])

add_heading_2(f"3.2 Catálogo Completo de Medidas DAX ({len(dax_rows)} Medidas en _Medidas)")
add_styled_table(
    ["Carpeta", "Medida", "Formato", "Expresión DAX"],
    dax_rows,
    col_widths=[1.25, 1.55, 0.75, 3.25],
    font_size=7.5
)

add_heading_2("3.3 Resultados por Línea de Producto y Scorecard de Ejecutivos (Live Power BI)")
add_styled_table(
    ["Línea de Producto", "Ingresos Netos", "Utilidad Operativa", "Margen Operativo %", "Tasa Descuento %"],
    [
        ["Montaña (Mountain)", "$42,458,404", "$5,648,489", "13.30%", "0.44%"],
        ["Ruta (Road)", "$48,295,262", "$3,306,956", "6.85%", "0.14%"],
        ["Estándar (Standard)", "$2,541,630", "$528,343", "20.79%", "0.69%"],
        ["Sin Línea (NULL mapeado)", "$540,249", "$122,979", "22.76%", "0.08%"],
        ["Turismo (Touring)", "$16,010,837", "-$232,377", "-1.45%", "1.55%"]
    ],
    col_widths=[1.8, 1.3, 1.3, 1.2, 1.2],
    font_size=8.5
)

add_styled_table(
    ["Ejecutivo de Ventas", "Región", "Ventas B2B", "Cuota Asignada", "Cumpl. %", "Desc. B2B %", "Margen Op. B2B %"],
    [
        ["Linda C Mitchell", "North America", "$10,367,007", "$11,786,000", "88.0%", "0.74%", "-1.39%"],
        ["Jillian Carson", "North America", "$10,065,804", "$12,198,000", "82.5%", "0.29%", "-1.38%"],
        ["Michael G Blythe", "North America", "$9,293,903", "$11,162,000", "83.3%", "0.32%", "-1.71%"],
        ["Jae B Pak", "Europe", "$8,503,339", "$10,514,000", "80.9%", "0.45%", "-0.28%"],
        ["Tsvi Michael Reiter", "North America", "$7,171,013", "$8,541,000", "84.0%", "0.53%", "-1.49%"],
        ["Shu K Ito", "North America", "$6,427,006", "$7,804,000", "82.4%", "1.18%", "-5.61%"],
        ["José Edvaldo Saraiva", "North America", "$5,926,418", "$7,098,000", "83.5%", "0.64%", "-2.59%"],
        ["Ranjit R Varkey Chudukatil", "Europe", "$4,509,889", "$5,557,000", "81.2%", "0.86%", "-3.89%"],
        ["David R Campbell", "North America", "$3,729,945", "$4,025,000", "92.7%", "0.72%", "-1.25%"],
        ["Garrett R Vargas", "North America", "$3,609,447", "$4,365,000", "82.7%", "0.61%", "-3.59%"],
        ["Pamela O Ansman-Wolfe", "North America", "$3,325,103", "$3,551,000", "93.6%", "0.44%", "+0.73%"],
        ["Tete A Mensa-Annan", "North America", "$2,312,546", "$2,753,000", "84.0%", "0.66%", "-5.66%"],
        ["Rachel B Valdez", "Europe", "$1,827,067", "$2,287,000", "79.9%", "1.47%", "-7.97%"],
        ["Lynn N Tsoflias", "Pacific", "$1,421,811", "$1,687,000", "84.3%", "1.57%", "-9.28%"],
        ["Stephen Y Jiang", "North America", "$1,092,124", "$1,305,000", "83.7%", "1.77%", "-8.77%"],
        ["Amy E Alberts", "Europe", "$732,759", "$876,000", "83.6%", "0.74%", "-3.74%"],
        ["Syed E Abbas", "Pacific", "$172,524", "$205,000", "84.2%", "3.24%", "-15.21%"]
    ],
    col_widths=[1.65, 1.0, 0.95, 0.95, 0.7, 0.75, 0.8],
    font_size=7.8
)

# ==============================================================================
# SECCIÓN 4: COMPONENTE 3 — STORYTELLING Y RLS (30%)
# ==============================================================================
add_heading_1("4. Storytelling Ejecutivo, Diseño Visual y Validación de RLS (30%)")

add_heading_2("4.1 Arquitectura Visual sin Sobrecarga (4 Páginas en Power BI)")
doc.add_paragraph(
    "Cada página utiliza una retícula fija 1920×1080 con tema Fluent2-CY26SU10, fondo neutro (#F4F6F9), máximo 3 segmentadores desplegables en la cabecera, 4 tarjetas KPI superiores y 3 visuales enfocados:"
)
add_styled_table(
    ["Página del Dashboard", "Pregunta de Negocio que Responde", "Visuales Principales"],
    [
        ["1. Diagnóstico del Margen", "¿Por qué cae el margen si crecen los ingresos?", "Combo mensual Ingresos vs Margen %, Barras Categoría×Canal, Columnas Erosión anual, Tabla P&L"],
        ["2. Rentabilidad por Línea", "¿Qué líneas y subcategorías destruyen margen?", "Utilidad por Línea×Categoría, Dispersión Volumen vs Margen % por Subcategoría, Auditoría Mayorista/COGS"],
        ["3. Cuotas Ejecutivos", "¿Quién cumple cuota y a qué costo de margen?", "Ventas vs Cuota por Ejecutivo, Combo trimestral 12 ciclos (P01–P12), Scorecard Descuento vs Margen"],
        ["4. Riesgo Abandono B2B", "¿Qué cuentas corporativas están en riesgo de churn?", "Tiendas por Banda de Riesgo, Exposición por Región, Tabla priorizada por Score RFM (0–100)"]
    ],
    col_widths=[1.6, 2.2, 3.0],
    font_size=8.5
)

add_heading_2("4.2 Implementación y Comprobación Empírica de Row-Level Security (RLS)")
doc.add_paragraph(
    "Se definieron 5 roles de seguridad en el modelo TMDL y se verificaron empíricamente mediante consultas ADOMD con filtrado de rol e identidad simulada:"
)

p_img3 = doc.add_paragraph()
p_img3.alignment = WD_ALIGN_PARAGRAPH.CENTER
p_img3.add_run().add_picture(chart3_path, width=Inches(6.8))

add_styled_table(
    ["Rol RLS", "Filtro DAX Aplicado", "Ejecutivos", "Territorios", "Líneas FactSales", "Ingresos Netos", "Cuota", "Tiendas (Alto/Crítico)"],
    [
        ["Junta_Directiva", "Sin restricciones (Acceso total)", "18", "14", "121,317", "$109,846,381", "$95,714,000", "701 (179)"],
        ["Ejecutivo_Dinamico\n(michael9@adventure-works.com)", "LOWER(EmailAddress)=LOWER(USERPRINCIPALNAME()) || LOWER(LoginID)=LOWER(USERPRINCIPALNAME())", "1", "14", "7,069", "$9,293,903", "$11,162,000", "118 (72)"],
        ["Ejecutivo_Dinamico\n(adventure-works\\linda3)", "Filtro dinámico por LoginID sobre DimSalesPerson", "1", "14", "7,107", "$10,367,007", "$11,786,000", "69 (26)"],
        ["Region_NorthAmerica", "TerritoryGroup = \"North America\" (DimTerritory y DimCustomer)", "18", "7", "79,217", "$79,353,361", "$74,588,000", "541 (166)"],
        ["Region_Europe", "TerritoryGroup = \"Europe\" (DimTerritory y DimCustomer)", "18", "4", "27,042", "$19,837,684", "$19,234,000", "120 (11)"],
        ["Region_Pacific", "TerritoryGroup = \"Pacific\" (DimTerritory y DimCustomer)", "18", "2", "15,058", "$10,655,336", "$1,892,000", "40 (2)"]
    ],
    col_widths=[1.25, 1.75, 0.55, 0.55, 0.65, 0.8, 0.65, 0.75],
    font_size=7.4
)

# ==============================================================================
# SECCIÓN 5: GUÍA DE ARCHIVOS A SUBIR Y ENTREGA
# ==============================================================================
add_heading_1("5. Lista de Archivos a Subir para la Entrega")
doc.add_paragraph(
    "Para cumplir al 100% con los criterios de evaluación (Scripts SQL, Modelo Power BI con DAX/RLS e Informe Técnico), estos son los archivos que debes subir según lo que acepte tu aula virtual:"
)
add_styled_table(
    ["Archivo / Carpeta", "Qué Contiene", "Recomendación de Subida"],
    [
        ["Informe_Arquitectura_BI_AdventureWorks.docx", "Este informe en Word con análisis, capturas/gráficas, 3 scripts SQL, modelo, 39 medidas DAX y pruebas RLS.", "Subir siempre como documento principal."],
        ["AdventureWorks_Rentabilidad.pbix (exportado desde Power BI Desktop)", "Archivo único de Power BI con datos cargados, gráficos y RLS listo para abrir sin configurar proyecto.", "En Power BI Desktop: Archivo -> Guardar como -> .pbix (ideal si la plataforma solo acepta .pbix)."],
        ["sql/01_DDL_Create_DataMart.sql\nsql/02_DML_Load_DataMart.sql\nsql/03_Verify_SQL_Quality_And_Plans.sql", "Los 3 scripts SQL ejecutables e idempotentes.", "Subir sueltos o comprimidos en un .zip junto con el proyecto."],
        ["powerbi/ (AdventureWorks_Rentabilidad.pbip + carpetas .SemanticModel y .Report)", "Proyecto Power BI abierto (TMDL + PBIR) conectado a .\\TABULAR.", "Si entregas proyecto fuente completo, comprimir todo en un .zip."]
    ],
    col_widths=[2.3, 2.7, 1.8],
    font_size=8.5
)

doc.save(OUT_DOCX)
import shutil
shutil.rmtree(CHART_DIR, ignore_errors=True)
print("Documento Word generado:", OUT_DOCX, "Size bytes:", os.path.getsize(OUT_DOCX))
