# -*- coding: utf-8 -*-
"""
Generador del Informe Formal UTA - FISEI para la Guia Practica APE 5:
Creacion de una estructura Tabular (SSAS Tabular en Visual Studio + Excel OLAP)
sobre AdventureWorksDW2025 en la instancia DESTROYER\TABULAR.
"""

import os
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import qn, nsdecls

BASE_DIR = r"c:\Users\Matius\Desktop\Universidad\SSD\APE5_Tabular_AdventureWorksDW"
CAPTURAS_DIR = os.path.join(BASE_DIR, "capturas")
LOGOS_DIR = os.path.join(CAPTURAS_DIR, "logos")
DAX_VER_PATH = os.path.join(BASE_DIR, "dax", "01_Consultas_Verificacion_Tabular.dax")
OUTPUT_DOCX = os.path.join(BASE_DIR, "Informe_APE5_Tabular_AdventureWorksDW.docx")

# Colores institucionales UTA / FISEI
COLOR_UTA_RED = RGBColor(0x8B, 0x15, 0x1B)
COLOR_NAVY = RGBColor(0x1B, 0x36, 0x5D)
COLOR_DARK = RGBColor(0x1F, 0x29, 0x37)
COLOR_MUTED = RGBColor(0x4B, 0x55, 0x63)
HEX_UTA_RED = "8B151B"
HEX_NAVY = "1B365D"
HEX_LIGHT_BG = "F4F6F9"
HEX_CODE_BG = "F7F8FA"
HEX_BORDER = "CBD5E1"
HEX_ALT_ROW = "F8FAFC"


def set_cell_shading(cell, fill_hex):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = parse_xml(f'<w:shd {nsdecls("w")} w:fill="{fill_hex}"/>')
    tcPr.append(shd)


def set_cell_margins(cell, top=80, bottom=80, left=110, right=110):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = OxmlElement("w:tcMar")
    for m, val in [("top", top), ("bottom", bottom), ("left", left), ("right", right)]:
        node = OxmlElement(f"w:{m}")
        node.set(qn("w:w"), str(val))
        node.set(qn("w:type"), "dxa")
        tcMar.append(node)
    tcPr.append(tcMar)


def set_table_borders(table, color=HEX_BORDER, sz="4"):
    tblPr = table._tbl.tblPr
    borders = parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        f'  <w:top w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'  <w:left w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'  <w:bottom w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'  <w:right w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'  <w:insideH w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'  <w:insideV w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'</w:tblBorders>'
    )
    tblPr.append(borders)


def remove_table_borders(table):
    tblPr = table._tbl.tblPr
    borders = parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        f'  <w:top w:val="none"/><w:left w:val="none"/>'
        f'  <w:bottom w:val="none"/><w:right w:val="none"/>'
        f'  <w:insideH w:val="none"/><w:insideV w:val="none"/>'
        f'</w:tblBorders>'
    )
    tblPr.append(borders)


def set_paragraph_bottom_border(paragraph, color=HEX_UTA_RED, sz="12"):
    pPr = paragraph._p.get_or_add_pPr()
    pBdr = parse_xml(
        f'<w:pBdr {nsdecls("w")}>'
        f'  <w:bottom w:val="single" w:sz="{sz}" w:space="4" w:color="{color}"/>'
        f'</w:pBdr>'
    )
    pPr.append(pBdr)


def add_page_number_field(run):
    fldChar1 = parse_xml(r'<w:fldChar %s w:fldCharType="begin"/>' % nsdecls('w'))
    instrText = parse_xml(r'<w:instrText %s xml:space="preserve"> PAGE </w:instrText>' % nsdecls('w'))
    fldChar2 = parse_xml(r'<w:fldChar %s w:fldCharType="separate"/>' % nsdecls('w'))
    fldChar3 = parse_xml(r'<w:fldChar %s w:fldCharType="end"/>' % nsdecls('w'))
    run._r.append(fldChar1)
    run._r.append(instrText)
    run._r.append(fldChar2)
    run._r.append(fldChar3)


def add_numpages_field(run):
    fldChar1 = parse_xml(r'<w:fldChar %s w:fldCharType="begin"/>' % nsdecls('w'))
    instrText = parse_xml(r'<w:instrText %s xml:space="preserve"> NUMPAGES </w:instrText>' % nsdecls('w'))
    fldChar2 = parse_xml(r'<w:fldChar %s w:fldCharType="separate"/>' % nsdecls('w'))
    fldChar3 = parse_xml(r'<w:fldChar %s w:fldCharType="end"/>' % nsdecls('w'))
    run._r.append(fldChar1)
    run._r.append(instrText)
    run._r.append(fldChar2)
    run._r.append(fldChar3)


def add_section_heading(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(14)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    r.bold = True
    r.font.name = "Calibri"
    r.font.size = Pt(13)
    r.font.color.rgb = COLOR_UTA_RED
    set_paragraph_bottom_border(p, color=HEX_UTA_RED, sz="8")
    return p


def add_sub_heading(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(10)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    r.bold = True
    r.font.name = "Calibri"
    r.font.size = Pt(11.5)
    r.font.color.rgb = COLOR_NAVY
    return p


def add_body_p(doc, text, bold_prefix=None, space_after=5):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(space_after)
    p.paragraph_format.line_spacing = 1.15
    if bold_prefix:
        rb = p.add_run(bold_prefix)
        rb.bold = True
        rb.font.name = "Calibri"
        rb.font.size = Pt(10.5)
        rb.font.color.rgb = COLOR_DARK
    r = p.add_run(text)
    r.font.name = "Calibri"
    r.font.size = Pt(10.5)
    r.font.color.rgb = COLOR_DARK
    return p


def add_bullet(doc, bold_prefix, text):
    p = doc.add_paragraph(style="List Bullet")
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    p.paragraph_format.space_before = Pt(1)
    p.paragraph_format.space_after = Pt(3)
    p.paragraph_format.line_spacing = 1.12
    if bold_prefix:
        rb = p.add_run(bold_prefix)
        rb.bold = True
        rb.font.name = "Calibri"
        rb.font.size = Pt(10.5)
        rb.font.color.rgb = COLOR_DARK
    r = p.add_run(text)
    r.font.name = "Calibri"
    r.font.size = Pt(10.5)
    r.font.color.rgb = COLOR_DARK
    return p


def add_code_box(doc, title, code_text):
    tbl = doc.add_table(rows=2, cols=1)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    set_table_borders(tbl, color="CBD5E1", sz="4")

    hdr = tbl.cell(0, 0)
    set_cell_shading(hdr, HEX_NAVY)
    set_cell_margins(hdr, top=50, bottom=50, left=120, right=120)
    hp = hdr.paragraphs[0]
    hp.paragraph_format.space_before = Pt(0)
    hp.paragraph_format.space_after = Pt(0)
    hr = hp.add_run(title)
    hr.bold = True
    hr.font.name = "Calibri"
    hr.font.size = Pt(9.5)
    hr.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF)

    body = tbl.cell(1, 0)
    set_cell_shading(body, HEX_CODE_BG)
    set_cell_margins(body, top=80, bottom=80, left=120, right=120)
    bp = body.paragraphs[0]
    bp.paragraph_format.space_before = Pt(0)
    bp.paragraph_format.space_after = Pt(0)
    bp.paragraph_format.line_spacing = 1.05
    br = bp.add_run(code_text.strip())
    br.font.name = "Consolas"
    br.font.size = Pt(8.3)
    br.font.color.rgb = RGBColor(0x11, 0x18, 0x27)

    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_before = Pt(0)
    spacer.paragraph_format.space_after = Pt(4)


def add_styled_table(doc, headers, rows, col_widths=None, header_hex=HEX_NAVY):
    tbl = doc.add_table(rows=len(rows) + 1, cols=len(headers))
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    set_table_borders(tbl, color=HEX_BORDER, sz="4")

    hdr_cells = tbl.rows[0].cells
    trPr = tbl.rows[0]._tr.get_or_add_trPr()
    trPr.append(parse_xml(f'<w:tblHeader {nsdecls("w")}/>'))
    for i, h in enumerate(headers):
        c = hdr_cells[i]
        set_cell_shading(c, header_hex)
        set_cell_margins(c, top=65, bottom=65, left=85, right=85)
        c.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
        p = c.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(0)
        p.paragraph_format.space_after = Pt(0)
        r = p.add_run(h)
        r.bold = True
        r.font.name = "Calibri"
        r.font.size = Pt(9.3)
        r.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF)
        if col_widths:
            c.width = Inches(col_widths[i])

    for r_idx, row_data in enumerate(rows):
        row_cells = tbl.rows[r_idx + 1].cells
        bg = HEX_ALT_ROW if r_idx % 2 == 1 else "FFFFFF"
        for c_idx, val in enumerate(row_data):
            c = row_cells[c_idx]
            set_cell_shading(c, bg)
            set_cell_margins(c, top=52, bottom=52, left=85, right=85)
            c.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            p = c.paragraphs[0]
            p.paragraph_format.space_before = Pt(0)
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.08
            r = p.add_run(str(val))
            r.font.name = "Calibri"
            r.font.size = Pt(9.0)
            r.font.color.rgb = COLOR_DARK
            if col_widths:
                c.width = Inches(col_widths[c_idx])

    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_before = Pt(0)
    spacer.paragraph_format.space_after = Pt(4)
    return tbl


def add_figure(doc, image_filename, fig_num, caption_text, width_in=6.35):
    img_path = os.path.join(CAPTURAS_DIR, image_filename)
    if not os.path.exists(img_path):
        raise FileNotFoundError(f"Captura no encontrada: {img_path}")

    tbl = doc.add_table(rows=1, cols=1)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    set_table_borders(tbl, color="94A3B8", sz="4")
    cell = tbl.cell(0, 0)
    set_cell_margins(cell, top=40, bottom=40, left=40, right=40)
    p_img = cell.paragraphs[0]
    p_img.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_img.paragraph_format.space_before = Pt(0)
    p_img.paragraph_format.space_after = Pt(0)
    p_img.paragraph_format.keep_with_next = True
    p_img.add_run().add_picture(img_path, width=Inches(width_in))

    p_cap = doc.add_paragraph()
    p_cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_cap.paragraph_format.space_before = Pt(4)
    p_cap.paragraph_format.space_after = Pt(10)
    rb = p_cap.add_run(f"Figura {fig_num}. ")
    rb.bold = True
    rb.italic = True
    rb.font.name = "Calibri"
    rb.font.size = Pt(9.5)
    rb.font.color.rgb = COLOR_NAVY
    rt = p_cap.add_run(caption_text)
    rt.italic = True
    rt.font.name = "Calibri"
    rt.font.size = Pt(9.5)
    rt.font.color.rgb = COLOR_MUTED


def build_document():
    doc = Document()

    for section in doc.sections:
        section.page_width = Inches(8.27)
        section.page_height = Inches(11.69)
        section.top_margin = Inches(0.75)
        section.bottom_margin = Inches(0.75)
        section.left_margin = Inches(0.78)
        section.right_margin = Inches(0.78)
        section.different_first_page_header_footer = True

        hdr = section.header
        hp = hdr.paragraphs[0]
        hp.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        hr = hp.add_run("UTA – FISEI | Carrera de Software | Sistemas de Soporte de Decisiones – APE 5 (Estructura Tabular)")
        hr.font.name = "Calibri"
        hr.font.size = Pt(8.5)
        hr.font.color.rgb = COLOR_MUTED

        ftr = section.footer
        fp = ftr.paragraphs[0]
        fp.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        fr1 = fp.add_run("Informe Técnico APE 5 – Creación de una Estructura Tabular (SSAS Tabular & Excel)   |   Página ")
        fr1.font.name = "Calibri"
        fr1.font.size = Pt(8.5)
        fr1.font.color.rgb = COLOR_MUTED
        r_pg = fp.add_run()
        r_pg.font.name = "Calibri"
        r_pg.font.size = Pt(8.5)
        r_pg.font.color.rgb = COLOR_MUTED
        add_page_number_field(r_pg)
        fr2 = fp.add_run(" de ")
        fr2.font.name = "Calibri"
        fr2.font.size = Pt(8.5)
        fr2.font.color.rgb = COLOR_MUTED
        r_tot = fp.add_run()
        r_tot.font.name = "Calibri"
        r_tot.font.size = Pt(8.5)
        r_tot.font.color.rgb = COLOR_MUTED
        add_numpages_field(r_tot)

    # =========================================================================
    # ENCABEZADO INSTITUCIONAL UTA / FISEI
    # =========================================================================
    hdr_tbl = doc.add_table(rows=1, cols=3)
    hdr_tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    remove_table_borders(hdr_tbl)
    c_left, c_mid, c_right = hdr_tbl.rows[0].cells
    c_left.width = Inches(1.15)
    c_mid.width = Inches(4.4)
    c_right.width = Inches(1.15)

    uta_logo = os.path.join(LOGOS_DIR, "uta.png")
    fisei_logo = os.path.join(LOGOS_DIR, "fisei.png")
    if os.path.exists(uta_logo):
        pl = c_left.paragraphs[0]
        pl.alignment = WD_ALIGN_PARAGRAPH.CENTER
        pl.add_run().add_picture(uta_logo, width=Inches(0.95))
    if os.path.exists(fisei_logo):
        pr = c_right.paragraphs[0]
        pr.alignment = WD_ALIGN_PARAGRAPH.CENTER
        pr.add_run().add_picture(fisei_logo, width=Inches(0.95))

    pm = c_mid.paragraphs[0]
    pm.alignment = WD_ALIGN_PARAGRAPH.CENTER
    pm.paragraph_format.space_before = Pt(2)
    pm.paragraph_format.space_after = Pt(2)
    r1 = pm.add_run("UNIVERSIDAD TÉCNICA DE AMBATO\n")
    r1.bold = True
    r1.font.name = "Calibri"
    r1.font.size = Pt(13)
    r1.font.color.rgb = COLOR_UTA_RED

    r2 = pm.add_run("FACULTAD DE INGENIERÍA EN SISTEMAS, ELECTRÓNICA E INDUSTRIAL\n")
    r2.bold = True
    r2.font.name = "Calibri"
    r2.font.size = Pt(9.5)
    r2.font.color.rgb = COLOR_NAVY

    r3 = pm.add_run("INFORME DE GUÍA PRÁCTICA DE APLICACIÓN Y EXPERIMENTACIÓN DE LOS APRENDIZAJES (APE 5)")
    r3.bold = True
    r3.font.name = "Calibri"
    r3.font.size = Pt(9.5)
    r3.font.color.rgb = COLOR_DARK

    c_left.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
    c_mid.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
    c_right.vertical_alignment = WD_ALIGN_VERTICAL.CENTER

    p_div = doc.add_paragraph()
    p_div.paragraph_format.space_before = Pt(2)
    p_div.paragraph_format.space_after = Pt(8)
    set_paragraph_bottom_border(p_div, color=HEX_UTA_RED, sz="14")

    # =========================================================================
    # DATOS INFORMATIVOS (FORMATO OFICIAL UTA FISEI)
    # =========================================================================
    info_tbl = doc.add_table(rows=5, cols=2)
    info_tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    set_table_borders(info_tbl, color=HEX_BORDER, sz="6")

    info_rows = [
        ("FACULTAD: Ingeniería en Sistemas, Electrónica e Industrial", "CARRERA: Software"),
        ("NIVEL: Quinto \"A\"   |   UOC: Unidad Profesional", "ASIGNATURA: Sistemas de Soporte de Decisiones"),
        ("CICLO ACADÉMICO: Julio 2026 – Diciembre 2026", "MODALIDAD: Presencial (8 horas)"),
        ("DOCENTES PLANIFICADORES: Lic. Javier Santiago Vargas Paredes / Ing. M.Sc. Edison Homero Alvarez Mayorga", "ESTUDIANTE: Matías Morales"),
        ("INSTANCIA TABULAR: DESTROYER\\TABULAR (AdventureWorksDW2025)", "FECHA DE ENTREGA: 19 de noviembre de 2026"),
    ]
    for idx, (left_txt, right_txt) in enumerate(info_rows):
        for col_i, txt in enumerate([left_txt, right_txt]):
            cell = info_tbl.rows[idx].cells[col_i]
            set_cell_shading(cell, HEX_LIGHT_BG if idx % 2 == 0 else "FFFFFF")
            set_cell_margins(cell, top=55, bottom=55, left=95, right=95)
            p = cell.paragraphs[0]
            p.paragraph_format.space_before = Pt(0)
            p.paragraph_format.space_after = Pt(0)
            label, val = txt.split(":", 1)
            rl = p.add_run(label + ":")
            rl.bold = True
            rl.font.name = "Calibri"
            rl.font.size = Pt(9.0)
            rl.font.color.rgb = COLOR_NAVY
            rv = p.add_run(val)
            rv.font.name = "Calibri"
            rv.font.size = Pt(9.0)
            rv.font.color.rgb = COLOR_DARK

    # =========================================================================
    # I. TEMA Y II. OBJETIVO
    # =========================================================================
    add_section_heading(doc, "I. TEMA")
    add_body_p(doc, "Creación de una estructura Tabular.")

    add_section_heading(doc, "II. OBJETIVO")
    add_body_p(
        doc,
        "Crear, configurar, desplegar y probar un modelo tabular de SQL Server Analysis Services (SSAS Tabular) "
        "a partir de la base de datos AdventureWorksDW (versión instalada AdventureWorksDW2025 restaurada sobre "
        "la instancia DESTROYER\\TABULAR), incorporando formato estandarizado de columnas, columnas calculadas, "
        "jerarquías, medidas DAX y explotación en vivo mediante tablas dinámicas y gráficos en Microsoft Excel."
    )

    # =========================================================================
    # III. LISTADO DE EQUIPOS, MATERIALES Y RECURSOS
    # =========================================================================
    add_section_heading(doc, "III. LISTADO DE EQUIPOS, MATERIALES Y RECURSOS")
    add_styled_table(
        doc,
        headers=["Recurso / Componente", "Especificación / Versión Verificada", "Función en la Práctica"],
        rows=[
            ["Computador / Entorno", "Windows 11 x64 – Host DESTROYER (DESTROYER\\Matius)", "Estación de diseño y pruebas OLAP"],
            ["Motor SQL Server", "SQL Server 2025 (MSSQL$TABULAR) – Instancia DESTROYER\\TABULAR", "Aloja la BD origen AdventureWorksDW2025"],
            ["Analysis Services Tabular", "SSAS Tabular (MSOLAP$TABULAR v17.0.25.223, Compat. 1600)", "Motor analítico en memoria VertiPaq"],
            ["SQL Server Browser", "Servicio SQLBrowser (Running)", "Resolución de puerto para instancia nombrada"],
            ["Visual Studio", "Visual Studio Community 2026 (v18.10.3) + SSAS Projects", "Diseño del modelo tabular (Model.bim)"],
            ["Microsoft Excel", "Microsoft Excel 365 con proveedor nativo MSOLAP", "Tablas dinámicas, gráficos y segmentación"],
        ],
        col_widths=[1.65, 2.75, 2.30],
    )

    # =========================================================================
    # IV. ARQUITECTURA DEL MODELO TABULAR
    # =========================================================================
    add_section_heading(doc, "IV. ARQUITECTURA DE LA ESTRUCTURA TABULAR (MODELO ESTRELLA)")
    add_body_p(
        doc,
        "Previo al diseño del modelo se iniciaron los servicios SQLBrowser, MSSQL$TABULAR y MSOLAP$TABULAR, "
        "se restauró la base de datos AdventureWorksDW2025 directamente sobre DESTROYER\\TABULAR y se otorgó "
        "el rol db_datareader a la cuenta de servicio NT SERVICE\\MSOLAP$TABULAR para permitir el procesamiento "
        "Full en memoria. La Tabla 2 describe las seis tablas del esquema estrella implementado en el proyecto "
        "APE5_Tabular_AdventureWorksDW."
    )
    add_styled_table(
        doc,
        headers=["Tabla Tabular", "Rol", "Filas Procesadas", "Enriquecimiento / Jerarquía Implementada"],
        rows=[
            ["FactInternetSales", "Hechos", "60,398", "Claves foráneas ocultas, columna calculada UtilidadLinea y 12 medidas DAX."],
            ["DimDate", "Dimensión (Fecha)", "1,826", "Marcada como tabla de fechas (2010–2014), SortByColumn y jerarquía Calendario."],
            ["DimProduct", "Dimensión", "606", "Integra Categoría y Subcategoría, MargenUnitario, SegmentoPrecio y Jerarquia_Producto."],
            ["DimCustomer", "Dimensión", "18,484", "Integra Ciudad y País desde DimGeography y columna calculada SegmentoIngreso."],
            ["DimSalesTerritory", "Dimensión", "11", "Regiones comerciales con jerarquía Geografia_Ventas (Grupo -> Pais -> Region)."],
            ["DimPromotion", "Dimensión", "16", "Catálogo de promociones comerciales con PorcentajeDescuento formateado (0.00%)."],
        ],
        col_widths=[1.45, 1.10, 0.95, 3.20],
    )

    # =========================================================================
    # V. DESARROLLO PASO A PASO (LAS 5 INSTRUCCIONES DE LA APE 5)
    # =========================================================================
    doc.add_page_break()
    add_section_heading(doc, "V. DESARROLLO PASO A PASO DE LAS INSTRUCCIONES DE LA APE")

    # 5.1 NUEVO PROYECTO TABULAR
    add_sub_heading(doc, "5.1. Creación de un nuevo proyecto Tabular en Visual Studio")
    add_body_p(
        doc,
        "Se creó la solución APE5_Tabular_AdventureWorksDW.slnx y el proyecto de Analysis Services Tabular "
        "APE5_Tabular_AdventureWorksDW.smproj en Visual Studio 2026 con nivel de compatibilidad 1600 y servidor "
        "de despliegue configurado hacia DESTROYER\\TABULAR (base tabular APE5_Tabular_AdventureWorksDW). "
        "Al abrir el archivo Model.bim en el diseñador tabular con espacio de trabajo integrado (Integrated "
        "Workspace), se visualiza en Tabular Model Explorer la estructura completa de Data Sources, Tables, "
        "Relationships y Measures sin errores ni advertencias."
    )
    add_figure(
        doc,
        "00a_nuevo_proyecto_tabular_vs.png",
        1,
        "Asistente 'Create a new project' en Visual Studio 2026 filtrando y seleccionando la plantilla "
        "Analysis Services Tabular Project para inicializar la estructura tabular."
    )
    add_figure(
        doc,
        "01_proyecto_tabular_vs.png",
        2,
        "Proyecto Tabular APE5_Tabular_AdventureWorksDW abierto en Visual Studio 2026 mostrando Model.bim, "
        "Tabular Model Explorer y Error List con 0 errores y 0 advertencias."
    )

    # 5.2 CONEXION A SQL SERVER Y CARGA DE TABLAS
    add_sub_heading(doc, "5.2. Creación de conexión de Origen de datos a SQL Server y carga de AdventureWorksDW2025")
    add_body_p(
        doc,
        "En la sección Data Sources se configuró el origen de datos SQL_DESTROYER_TABULAR_AdventureWorksDW2025 "
        "mediante el proveedor OLE DB (SQLOLEDB) apuntando a la instancia DESTROYER\\TABULAR y la base de datos "
        "AdventureWorksDW2025 con Autenticación Integrada de Windows (Integrated Security=SSPI) e impersonación "
        "mediante la cuenta de servicio (ImpersonateServiceAccount). La conectividad fue validada mediante "
        "Test Connection obteniendo confirmación positiva y posteriormente se ejecutó Process All para cargar "
        "en memoria las 6 tablas del modelo."
    )
    add_figure(
        doc,
        "02_conexion_origen_sql_tabular.png",
        3,
        "Configuración de la cadena de conexión a DESTROYER\\TABULAR (AdventureWorksDW2025) y confirmación "
        "de conectividad exitosa (\"Test connection succeeded.\")."
    )
    add_figure(
        doc,
        "02a_asistente_importar_sql_tabular.png",
        4,
        "Proceso de definición y mapeo de la consulta SQL en Edit Table Properties (FactInternetSales) "
        "sobre la conexión SQL_DESTROYER_TABULAR_AdventureWorksDW2025."
    )
    add_figure(
        doc,
        "03_procesamiento_tablas_vs.png",
        5,
        "Ejecución exitosa de Process All en Visual Studio 2026 transfiriendo las 6 tablas desde "
        "AdventureWorksDW2025 (6 Total, 6 Success, 0 Error; 60,398 filas en FactInternetSales)."
    )
    add_body_p(
        doc,
        "En la vista de diagrama (Diagram View) y en el diálogo Manage Relationships se definieron y verificaron "
        "las cinco relaciones activas de cardinalidad muchos a uno (N:1) con filtrado unidireccional desde las "
        "dimensiones hacia la tabla de hechos central FactInternetSales, ocultando las claves técnicas subrogadas "
        "(*Key) de las herramientas cliente para garantizar una experiencia limpia en Excel."
    )
    add_figure(
        doc,
        "04a_administrar_relaciones_vs.png",
        6,
        "Diálogo Manage Relationships en Visual Studio 2026 evidenciando el proceso de configuración de las "
        "5 relaciones estrella activas (Many to One *:1 con dirección de filtro hacia FactInternetSales)."
    )
    add_figure(
        doc,
        "04_modelo_diagrama_estrella.png",
        7,
        "Vista de diagrama (Diagram View) del modelo estrella APE5_Tabular_AdventureWorksDW mostrando "
        "FactInternetSales al centro con sus 5 dimensiones relacionadas (1:*) y jerarquías."
    )

    # 5.3 FORMATO DE COLUMNAS
    doc.add_page_break()
    add_sub_heading(doc, "5.3. Modificación de columnas al formato requerido")
    add_body_p(
        doc,
        "Se estandarizaron los tipos de datos, máscaras de formato, propiedades de agregación, ordenación "
        "cronológica (SortByColumn) y visibilidad en todas las tablas del modelo, además de incorporar tres "
        "columnas calculadas DAX (UtilidadLinea en FactInternetSales, MargenUnitario y SegmentoPrecio en "
        "DimProduct, y SegmentoIngreso en DimCustomer). La Tabla 3 resume las reglas de formateo aplicadas."
    )
    add_styled_table(
        doc,
        headers=["Tabla(s)", "Columnas Modificadas", "Tipo / Formato Aplicado", "Propósito Analítico"],
        rows=[
            ["FactInternetSales / DimProduct / DimCustomer", "SalesAmount, TotalProductCost, TaxAmt, Freight, UnitPrice, UtilidadLinea, CostoEstandar, PrecioLista, MargenUnitario, IngresoAnual", "Currency ($#,0.00;($#,0.00);$#,0.00)", "Presentación monetaria uniforme en medidas y reportes Excel."],
            ["FactInternetSales / DimDate", "OrderDate, DueDate, ShipDate, FullDateAlternateKey", "DateTime (yyyy-MM-dd)", "Estándar ISO sin componente horario innecesario."],
            ["FactInternetSales", "OrderQuantity", "Int64 (#,0)", "Separador de miles en cantidades enteras."],
            ["DimPromotion", "PorcentajeDescuento", "Double (0.00%)", "Lectura directa de porcentajes de descuento."],
            ["DimDate", "Mes, Trimestre", "SortByColumn (MonthNumberOfYear, CalendarQuarter)", "Orden cronológico Enero–Diciembre y T1–T4."],
            ["Todas las tablas", "DateKey, ProductKey, CustomerKey, SalesTerritoryKey, PromotionKey, OrderDateKey", "IsHidden = True; SummarizeBy = None", "Evita sumas accidentales de claves en Tablas Dinámicas."],
        ],
        col_widths=[1.40, 2.15, 1.55, 1.60],
    )
    add_figure(
        doc,
        "05_formato_columnas_vs.png",
        8,
        "Vista de cuadrícula de FactInternetSales evidenciando fechas yyyy-MM-dd, columnas monetarias con "
        "formato $#,0.00, la columna calculada UtilidadLinea y sus propiedades en el panel Properties."
    )

    # 5.4 MEDIDAS DAX
    doc.add_page_break()
    add_sub_heading(doc, "5.4. Creación de las medidas DAX")
    add_body_p(
        doc,
        "En la cuadrícula de medidas de FactInternetSales se construyeron 12 medidas DAX organizadas en tres "
        "carpetas de visualización (Indicadores Financieros, Indicadores Operativos e Inteligencia de Tiempo), "
        "aplicando la función segura DIVIDE para prevenir divisiones por cero, variables VAR para legibilidad "
        "y SAMEPERIODLASTYEAR sobre la tabla de fechas marcada DimDate para el análisis interanual (YoY)."
    )
    add_styled_table(
        doc,
        headers=["Medida DAX", "Carpeta", "Expresión DAX", "Valor Global"],
        rows=[
            ["Ventas Totales", "Indicadores Financieros", "SUM(FactInternetSales[SalesAmount])", "$29,358,677.22"],
            ["Costo Total", "Indicadores Financieros", "SUM(FactInternetSales[TotalProductCost])", "$17,277,793.58"],
            ["Utilidad Bruta", "Indicadores Financieros", "[Ventas Totales] - [Costo Total]", "$12,080,883.65"],
            ["Margen Bruto %", "Indicadores Financieros", "DIVIDE([Utilidad Bruta], [Ventas Totales], 0)", "41.15%"],
            ["Impuestos Totales", "Indicadores Financieros", "SUM(FactInternetSales[TaxAmt])", "$2,348,694.23"],
            ["Flete Total", "Indicadores Financieros", "SUM(FactInternetSales[Freight])", "$733,969.61"],
            ["Unidades Vendidas", "Indicadores Operativos", "SUM(FactInternetSales[OrderQuantity])", "60,398"],
            ["Total Ordenes", "Indicadores Operativos", "DISTINCTCOUNT(FactInternetSales[SalesOrderNumber])", "27,659"],
            ["Ticket Promedio", "Indicadores Operativos", "DIVIDE([Ventas Totales], [Total Ordenes], 0)", "$1,061.45"],
            ["Clientes Activos", "Indicadores Operativos", "DISTINCTCOUNT(FactInternetSales[CustomerKey])", "18,484"],
            ["Ventas Anio Anterior", "Inteligencia de Tiempo", "CALCULATE([Ventas Totales], SAMEPERIODLASTYEAR(DimDate[FullDateAlternateKey]))", "Por año (YoY)"],
            ["Crecimiento YoY %", "Inteligencia de Tiempo", "VAR Prev = [Ventas Anio Anterior] RETURN IF(NOT ISBLANK(Prev), DIVIDE([Ventas Totales] - Prev, Prev, 0))", "+179.87% (2013)"],
        ],
        col_widths=[1.35, 1.25, 2.95, 1.15],
    )
    add_figure(
        doc,
        "06_medidas_dax_vs.png",
        9,
        "Cuadrícula de medidas DAX de FactInternetSales en Visual Studio 2026 mostrando la fórmula de "
        "Margen Bruto %, sus propiedades (Percentage, 2 decimales) y los valores calculados en tiempo real."
    )

    if os.path.exists(DAX_VER_PATH):
        with open(DAX_VER_PATH, "r", encoding="utf-8") as f:
            dax_code = f.read()
        add_code_box(doc, "Consultas DAX de verificación ejecutadas sobre DESTROYER\\TABULAR (01_Consultas_Verificacion_Tabular.dax)", dax_code)

    # 5.5 DESPLIEGUE Y CONEXION EN VIVO DESDE EXCEL
    doc.add_page_break()
    add_sub_heading(doc, "5.5. Despliegue en DESTROYER\\TABULAR y pruebas en vivo en Microsoft Excel")
    add_body_p(
        doc,
        "El modelo tabular fue desplegado y procesado en modo Full directamente en la instancia de Analysis "
        "Services DESTROYER\\TABULAR bajo el nombre APE5_Tabular_AdventureWorksDW. Posteriormente se conectó "
        "Microsoft Excel en vivo al cubo tabular utilizando el proveedor nativo MSOLAP "
        "(Data Source=DESTROYER\\TABULAR; Initial Catalog=APE5_Tabular_AdventureWorksDW; Cube=Model), "
        "construyendo el libro Analisis_Tabular_AdventureWorksDW.xlsx con tres Tablas Dinámicas OLAP, dos "
        "Gráficos Dinámicos y una Segmentación de Datos (Slicer) interactiva por Categoría de Producto."
    )
    add_figure(
        doc,
        "07a_excel_asistente_analysis_services.png",
        10,
        "Paso 1 en Microsoft Excel (Datos -> Obtener datos -> Desde una base de datos -> De Analysis Services): "
        "Asistente para la conexión de datos configurando el servidor DESTROYER\\TABULAR con Autenticación de Windows."
    )
    add_figure(
        doc,
        "07b_excel_seleccion_cubo_tabular.png",
        11,
        "Paso 2 del Asistente para la conexión de datos en Microsoft Excel seleccionando la base tabular "
        "APE5_Tabular_AdventureWorksDW y el cubo Model (CUBE) desplegado en DESTROYER\\TABULAR."
    )
    add_figure(
        doc,
        "07_excel_conexion_tabular.png",
        12,
        "Conexión en vivo de Microsoft Excel al modelo tabular APE5_Tabular_AdventureWorksDW en "
        "DESTROYER\\TABULAR mostrando el panel Campos de tabla dinámica y las 3 Tablas Dinámicas OLAP."
    )
    add_figure(
        doc,
        "08_excel_dashboard_graficos.png",
        13,
        "Prueba funcional completa en Microsoft Excel evidenciando análisis tabular (3 Tablas Dinámicas) "
        "y visual (2 Gráficos Dinámicos + Slicer por Categoría) conectados en tiempo real al servidor SSAS."
    )

    # =========================================================================
    # VI. RESULTADOS OBTENIDOS
    # =========================================================================
    doc.add_page_break()
    add_section_heading(doc, "VI. RESULTADOS OBTENIDOS")
    add_body_p(
        doc,
        "Se obtuvo una estructura tabular operativa en memoria sobre DESTROYER\\TABULAR y un tablero conectado "
        "en Microsoft Excel que permite explorar los 60,398 registros de ventas en milisegundos. Las Tablas 5 "
        "y 6 consolidan los principales hallazgos extraídos directamente de las Tablas Dinámicas OLAP."
    )
    add_styled_table(
        doc,
        headers=["Año", "Ventas Totales ($)", "Costo Total ($)", "Utilidad Bruta ($)", "Margen Bruto %", "Órdenes", "Crecimiento YoY %"],
        rows=[
            ["2010", "$43,421.04", "$25,572.06", "$17,848.97", "41.11%", "14", "—"],
            ["2011", "$7,075,525.93", "$4,231,462.19", "$2,844,063.74", "40.20%", "2,216", "+16,195.16%"],
            ["2012", "$5,842,485.20", "$3,414,478.17", "$2,428,007.03", "41.56%", "3,269", "-17.43%"],
            ["2013", "$16,351,550.34", "$9,586,139.37", "$6,765,410.97", "41.37%", "21,289", "+179.87%"],
            ["2014 (parcial)", "$45,694.72", "$20,141.78", "$25,552.94", "55.92%", "871", "-99.72%"],
            ["Total General", "$29,358,677.22", "$17,277,793.58", "$12,080,883.65", "41.15%", "27,659", "—"],
        ],
        col_widths=[0.95, 1.05, 1.05, 1.05, 0.85, 0.70, 1.05],
    )

    add_styled_table(
        doc,
        headers=["País / Categoría", "Dimensión", "Ventas Totales ($)", "Utilidad Bruta ($)", "Margen Bruto %", "Unidades"],
        rows=[
            ["United States", "Territorio", "$9,389,789.51", "$3,900,980.80", "41.54%", "21,344"],
            ["Australia", "Territorio", "$9,061,000.58", "$3,685,855.08", "40.68%", "13,345"],
            ["United Kingdom", "Territorio", "$3,391,712.21", "$1,390,490.78", "41.00%", "6,906"],
            ["Germany", "Territorio", "$2,894,312.34", "$1,187,370.77", "41.02%", "5,625"],
            ["France", "Territorio", "$2,644,017.71", "$1,086,264.72", "41.08%", "5,558"],
            ["Canada", "Territorio", "$1,977,844.86", "$829,921.50", "41.96%", "7,620"],
            ["Bikes", "Categoría", "$28,318,144.65", "$11,505,796.50", "40.63%", "15,205"],
            ["Accessories", "Categoría", "$700,759.96", "$438,674.57", "62.60%", "36,092"],
            ["Clothing", "Categoría", "$339,772.61", "$136,412.58", "40.15%", "9,101"],
        ],
        col_widths=[1.45, 0.90, 1.25, 1.25, 0.95, 0.90],
    )

    # =========================================================================
    # VII. CONCLUSIONES
    # =========================================================================
    add_section_heading(doc, "VII. CONCLUSIONES")
    add_bullet(
        doc,
        "Agilidad en prototipado analítico: ",
        "La estructura tabular posibilita crear rápidamente prototipos de soluciones de Business Intelligence "
        "gracias a su paradigma relacional en memoria (VertiPaq), permitiendo modelar 6 tablas, 5 relaciones, "
        "3 jerarquías y 12 medidas DAX con tiempos de procesamiento inferiores a un segundo."
    )
    add_bullet(
        doc,
        "Comprensión ejecutiva mediante Excel conectado en vivo: ",
        "El análisis de los datos con Microsoft Excel facilita el entendimiento inmediato de los hechos sobre "
        "los que se requiere tomar decisiones; por ejemplo, se identificó al instante que 2013 impulsó un "
        "crecimiento interanual de +179.87%, que Estados Unidos y Australia concentran el 62.85% de las ventas, "
        "y que Accessories alcanza el margen más rentable (62.60%) pese a representar un menor ticket promedio."
    )
    add_bullet(
        doc,
        "Escalabilidad del modelo tabular: ",
        "Las estructuras tabulares manejan sin problemas un número importante de tablas de datos y decenas de "
        "miles de transacciones simultáneamente (más de 81,000 filas totales entre hechos y dimensiones en este "
        "laboratorio), respondiendo instantáneamente a filtros interactivos y segmentaciones sin recalcular "
        "consultas pesadas contra el motor relacional."
    )

    # =========================================================================
    # VIII. RECOMENDACIONES
    # =========================================================================
    add_section_heading(doc, "VIII. RECOMENDACIONES")
    add_bullet(
        doc,
        "Profundización en Excel analítico avanzado: ",
        "Aunque la mayoría de los usuarios están familiarizados con Excel, el aprovechamiento real de modelos "
        "tabulares mediante tablas dinámicas OLAP, segmentaciones conectadas a múltiples cachés y gráficos "
        "dinámicos complejos requiere formación específica en modelado dimensional y expresiones DAX."
    )
    add_bullet(
        doc,
        "Buenas prácticas de modelado tabular: ",
        "Marcar explícitamente la tabla de fechas (DataCategory = Time y clave sobre la columna DateTime), "
        "ocultar claves subrogadas (*Key), ordenar meses mediante SortByColumn y agrupar medidas en Display "
        "Folders mejora sustancialmente la usabilidad para el usuario final y garantiza la exactitud de las "
        "funciones de inteligencia de tiempo (SAMEPERIODLASTYEAR)."
    )
    add_bullet(
        doc,
        "Gobierno de servicios e instancias nombradas: ",
        "Al desplegar modelos en una instancia nombrada como DESTROYER\\TABULAR, mantener activo el servicio "
        "SQL Server Browser (SQLBrowser) y otorgar permisos mínimos de lectura (db_datareader) a la cuenta "
        "NT SERVICE\\MSOLAP$TABULAR evita errores de descubrimiento y credenciales durante el procesamiento."
    )

    # =========================================================================
    # IX. BIBLIOGRAFIA (REFERENCIAS OFICIALES DE LA GUIA APE 5)
    # =========================================================================
    add_section_heading(doc, "IX. BIBLIOGRAFÍA")
    refs = [
        "Arino, M. Á. (2024). Toma de decisiones y gobierno de organizaciones (1.ª ed.). Madrid, España: Deusto. "
        "Disponible en: https://0x102pgh7-y-https-elibro-net.itmsp.museknowledge.com/es/lc/uta/titulos/291467",
        "Fuentes Adrianzén, D. J. (2021). Modelo integrado de inteligencia de negocios como soporte a la toma "
        "de decisiones en la gestión comercial de las mypes (1.ª ed.). Madrid, España: Universidad Señor de Sipán. "
        "Disponible en: https://0x102pgh7-y-https-elibro-net.itmsp.museknowledge.com/es/lc/uta/titulos/228906",
        "Galdos, G. (2016). Toma de decisiones (2.ª ed.). Bogotá, Colombia: Ecoe Ediciones. [Código biblioteca UTA: BFisei2349a].",
        "Larson, B. (2017). Delivering Business Intelligence with Microsoft SQL Server 2016 (4th ed.). New York, USA: "
        "McGraw-Hill. [Código biblioteca UTA: BFisei2184a].",
    ]
    for ref in refs:
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
        p.paragraph_format.left_indent = Inches(0.35)
        p.paragraph_format.first_line_indent = Inches(-0.35)
        p.paragraph_format.space_before = Pt(2)
        p.paragraph_format.space_after = Pt(5)
        p.paragraph_format.line_spacing = 1.15
        r = p.add_run(ref)
        r.font.name = "Calibri"
        r.font.size = Pt(10)
        r.font.color.rgb = COLOR_DARK

    doc.save(OUTPUT_DOCX)
    print("Documento Word APE 5 generado exitosamente en:", OUTPUT_DOCX)
    print(f"Resumen: {len(doc.paragraphs)} parrafos, {len(doc.tables)} tablas, {len(doc.inline_shapes)} imagenes incrustadas.")


if __name__ == "__main__":
    build_document()
