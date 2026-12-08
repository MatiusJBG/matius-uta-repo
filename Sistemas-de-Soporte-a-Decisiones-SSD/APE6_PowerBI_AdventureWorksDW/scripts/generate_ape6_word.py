# -*- coding: utf-8 -*-
"""
Generador del Informe Formal UTA - FISEI para la Guia Practica APE 6:
Creacion de un dashboard con Power BI a partir de la base de datos tabular
AdventureWorksDW2025 (FactInternetSales) en la instancia DESTROYER\TABULAR.
"""

import os
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import qn, nsdecls

BASE_DIR = r"c:\Users\Matius\Desktop\Universidad\SSD\APE6_PowerBI_AdventureWorksDW"
CAPTURAS_DIR = os.path.join(BASE_DIR, "capturas")
LOGOS_DIR = os.path.join(CAPTURAS_DIR, "logos")
OUTPUT_DOCX = os.path.join(BASE_DIR, "Informe_APE6_PowerBI_AdventureWorksDW.docx")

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
        hr = hp.add_run("UTA – FISEI | Carrera de Software | Sistemas de Soporte de Decisiones – APE 6 (Dashboard en Power BI)")
        hr.font.name = "Calibri"
        hr.font.size = Pt(8.5)
        hr.font.color.rgb = COLOR_MUTED

        ftr = section.footer
        fp = ftr.paragraphs[0]
        fp.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        fr1 = fp.add_run("Informe Técnico APE 6 – Creación de un Dashboard con Power BI (FactInternetSales)   |   Página ")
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

    r3 = pm.add_run("INFORME DE GUÍA PRÁCTICA DE APLICACIÓN Y EXPERIMENTACIÓN DE LOS APRENDIZAJES (APE 6)")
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
        ("DOCENTES PLANIFICADORES: Lic. Javier Santiago Vargas Paredes / Ing. M.Sc. Edison Homero Alvarez Mayorga", "ESTUDIANTE: Matías Morales Aigaje"),
        ("INSTANCIA TABULAR Y PBI: DESTROYER\\TABULAR (AdventureWorksDW2025)", "FECHA DE ENTREGA: 19 de noviembre de 2026"),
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
    add_body_p(doc, "Creación de un dashboard con Power BI.")

    add_section_heading(doc, "II. OBJETIVO")
    add_body_p(
        doc,
        "Crear un dashboard profesional en Microsoft Power BI Desktop a partir de la base de datos tabular "
        "AdventureWorksDW (versión instalada AdventureWorksDW2025 sobre la instancia DESTROYER\\TABULAR, con foco "
        "en la tabla de hechos central FactInternetSales), partiendo desde la estructura tabular en Visual Studio "
        "(proyecto Tabular, conexión a SQL Server, formateo estandarizado de columnas y medidas DAX) hasta el diseño "
        "de un tablero interactivo de dos páginas con análisis tabular y gráfico."
    )

    # =========================================================================
    # III. LISTADO DE EQUIPOS, MATERIALES Y RECURSOS
    # =========================================================================
    add_section_heading(doc, "III. LISTADO DE EQUIPOS, MATERIALES Y RECURSOS")
    add_styled_table(
        doc,
        headers=["Recurso / Componente", "Especificación / Versión Verificada", "Función en la Práctica"],
        rows=[
            ["Computador / Entorno", "Windows 11 x64 – Host DESTROYER (DESTROYER\\Matius)", "Estación de modelado tabular y BI"],
            ["Motor SQL Server Tabular", "SQL Server 2025 (MSSQL$TABULAR) – Instancia DESTROYER\\TABULAR", "Aloja AdventureWorksDW2025 y vistas dbo.vw_APE6_*"],
            ["SSAS Tabular", "MSOLAP$TABULAR v17.0.25.223 (Nivel Compatibilidad 1600)", "Motor analítico VertiPaq para el cubo APE5_Tabular_AdventureWorksDW"],
            ["Visual Studio", "Visual Studio Community 2026 (v18.10.3) + SSAS Projects", "Construcción del proyecto tabular (Model.bim)"],
            ["Power BI Desktop", "Microsoft Power BI Desktop (.pbip TMDL + PBIR)", "Modelo estrella, medidas DAX y dashboard ejecutivo de 2 páginas"],
            ["Microsoft Excel & IA / TAC", "Excel 365 (MSOLAP) y herramientas TAC", "Validación cruzada tabular y documentación técnica"],
        ],
        col_widths=[1.65, 2.75, 2.30],
    )

    # =========================================================================
    # IV. ARQUITECTURA DE LA BASE TABULAR EN DESTROYER\TABULAR
    # =========================================================================
    add_section_heading(doc, "IV. ARQUITECTURA DE LA ESTRUCTURA TABULAR (FactInternetSales)")
    add_body_p(
        doc,
        "Para garantizar trazabilidad total entre la base de datos relacional AdventureWorksDW2025 en DESTROYER\\TABULAR, "
        "el modelo SSAS Tabular diseñado en Visual Studio 2026 y el proyecto Power BI Desktop "
        "(APE6_Dashboard_FactInternetSales.pbip), se implementó un esquema estrella centrado en FactInternetSales "
        "(60,398 líneas de venta) respaldado por vistas SQL optimizadas (dbo.vw_APE6_*) y serializado en formato "
        "moderno TMDL/PBIR. La Tabla 2 resume la estructura cargada en memoria."
    )
    add_styled_table(
        doc,
        headers=["Tabla del Modelo", "Rol", "Filas Cargadas", "Enriquecimiento, Formato y Jerarquía"],
        rows=[
            ["FactInternetSales", "Hechos (Central)", "60,398", "Claves *Key ocultas, fechas yyyy-MM-dd, columnas monetarias $#,0.00, columna calculada UtilidadLinea y 12 medidas DAX."],
            ["DimDate", "Dimensión Tiempo", "1,826", "DataCategory = Time (2010–2014), clave en FullDateAlternateKey, ordenación SortByColumn y jerarquía Calendario."],
            ["DimProduct", "Dimensión", "606", "Categoría y Subcategoría desnormalizadas, columnas calculadas MargenUnitario y SegmentoPrecio, jerarquía Jerarquia_Producto."],
            ["DimCustomer", "Dimensión", "18,484", "Atributos demográficos, Ciudad, País e IngresoAnual ($#,0.00) con segmento calculado SegmentoIngreso."],
            ["DimSalesTerritory", "Dimensión", "11", "Jerarquía Geografia_Ventas (Grupo -> Pais -> Region)."],
            ["DimPromotion", "Dimensión", "16", "Campañas promocionales con PorcentajeDescuento formateado (0.00%)."],
        ],
        col_widths=[1.35, 1.05, 0.85, 3.45],
    )

    # =========================================================================
    # V. DESARROLLO PASO A PASO (INSTRUCCIONES OFICIALES APE 6)
    # =========================================================================
    doc.add_page_break()
    add_section_heading(doc, "V. DESARROLLO PASO A PASO DE LAS INSTRUCCIONES DEL APE 6")

    # 5.1 NUEVO PROYECTO TABULAR EN VISUAL STUDIO
    add_sub_heading(doc, "5.1. Cree un nuevo proyecto Tabular en Visual Studio")
    add_body_p(
        doc,
        "Como base de la arquitectura tabular se abrió en Visual Studio 2026 el proyecto de Analysis Services Tabular "
        "(nivel de compatibilidad 1600) con espacio de trabajo integrado (Integrated Workspace) y destino de "
        "despliegue configurado hacia DESTROYER\\TABULAR. En Tabular Model Explorer se visualizan los orígenes de "
        "datos, las 6 tablas, las 5 relaciones estrella y las medidas sin errores ni advertencias."
    )
    add_figure(
        doc,
        "00a_nuevo_proyecto_tabular_vs.png",
        1,
        "Asistente 'Create a new project' en Visual Studio 2026 seleccionando la plantilla "
        "Analysis Services Tabular Project para iniciar el proyecto tabular."
    )
    add_figure(
        doc,
        "01_proyecto_tabular_vs.png",
        2,
        "Proyecto Tabular en Visual Studio 2026 mostrando Model.bim, Tabular Model Explorer y Error List con 0 errores."
    )

    # 5.2 CONEXION A SQL SERVER Y ADVENTUREWORKSDW
    add_sub_heading(doc, "5.2. Cree una conexión de Origen de datos a SQL Server y la BD AdventureWorksDW2025")
    add_body_p(
        doc,
        "Se configuró la conexión de origen de datos hacia la instancia DESTROYER\\TABULAR y la base de datos "
        "AdventureWorksDW2025 utilizando Autenticación Integrada de Windows (SSPI). Tras validar Test Connection, "
        "definir las consultas de importación en Edit Table Properties, procesar las tablas mediante Process All y "
        "verificar las 5 relaciones en Manage Relationships, se incorporaron las 60,398 transacciones de "
        "FactInternetSales y sus 5 dimensiones relacionadas en esquema estrella (cardinalidad 1:* unidireccional)."
    )
    add_figure(
        doc,
        "02_conexion_origen_sql_tabular.png",
        3,
        "Conexión de origen de datos hacia DESTROYER\\TABULAR (AdventureWorksDW2025) con prueba exitosa."
    )
    add_figure(
        doc,
        "02a_asistente_importar_sql_tabular.png",
        4,
        "Proceso de definición de la consulta SQL en Edit Table Properties (FactInternetSales) sobre SQL Server DESTROYER\\TABULAR."
    )
    add_figure(
        doc,
        "03_procesamiento_tablas_vs.png",
        5,
        "Procesamiento completo de las 6 tablas en Visual Studio 2026 (60,398 filas en FactInternetSales, 0 errores)."
    )
    add_figure(
        doc,
        "04a_administrar_relaciones_vs.png",
        6,
        "Proceso de configuración en Manage Relationships (Visual Studio) con las 5 relaciones estrella Many to One (*:1)."
    )
    add_figure(
        doc,
        "04_modelo_diagrama_estrella.png",
        7,
        "Vista de diagrama en Visual Studio mostrando FactInternetSales y sus relaciones 1:* hacia las dimensiones."
    )

    # 5.3 MODIFICACION DE COLUMNAS AL FORMATO REQUERIDO
    doc.add_page_break()
    add_sub_heading(doc, "5.3. Modifique las columnas al formato requerido")
    add_body_p(
        doc,
        "Cada columna de hecho y atributo dimensional fue normalizada al formato analítico requerido antes de "
        "consumir el modelo en Power BI Desktop: máscaras monetarias ($#,0.00) para importes y costos, formato "
        "ISO de fecha (yyyy-MM-dd) para OrderDate, DueDate y ShipDate, porcentajes (0.00%) en descuentos, ocultamiento "
        "de claves subrogadas (*Key) con SummarizeBy = None y columnas calculadas DAX como UtilidadLinea, MargenUnitario, "
        "SegmentoPrecio y SegmentoIngreso."
    )
    add_styled_table(
        doc,
        headers=["Tabla(s)", "Columnas Estandarizadas", "Tipo y Máscara de Formato", "Objetivo en Power BI"],
        rows=[
            ["FactInternetSales / DimProduct / DimCustomer", "SalesAmount, TotalProductCost, TaxAmt, Freight, UnitPrice, UtilidadLinea, CostoEstandar, PrecioLista, MargenUnitario, IngresoAnual", "Decimal / Moneda ($#,0.00;($#,0.00);$#,0.00)", "Visualización financiera homogénea en tarjetas, ejes y tablas."],
            ["FactInternetSales / DimDate", "OrderDate, DueDate, ShipDate, FullDateAlternateKey", "DateTime (yyyy-MM-dd)", "Lectura cronológica clara sin hora residual."],
            ["FactInternetSales", "OrderQuantity", "Int64 (#,0)", "Conteo exacto con separador de miles."],
            ["DimPromotion", "PorcentajeDescuento", "Decimal / Porcentaje (0.00%)", "Comparabilidad porcentual por campaña."],
            ["DimDate", "Mes, Trimestre, AnioMes", "SortByColumn (MonthNumberOfYear, CalendarQuarter, AnioMesOrden)", "Ordenamiento temporal real y no alfabético en gráficos."],
            ["Todas las tablas", "DateKey, ProductKey, CustomerKey, SalesTerritoryKey, PromotionKey, OrderDateKey", "IsHidden = True; SummarizeBy = None", "Modelo limpio para diseño autoservicio sin claves expuestas."],
        ],
        col_widths=[1.40, 2.20, 1.55, 1.55],
    )
    add_figure(
        doc,
        "05_formato_columnas_vs.png",
        8,
        "Cuadrícula de FactInternetSales en Visual Studio evidenciando fechas yyyy-MM-dd, importes $#,0.00 y UtilidadLinea."
    )

    # 5.4 CREACION DE LAS MEDIDAS
    doc.add_page_break()
    add_sub_heading(doc, "5.4. Cree las medidas DAX sobre FactInternetSales")
    add_body_p(
        doc,
        "Se definieron 12 medidas DAX explícitas en FactInternetSales organizadas en tres carpetas temáticas "
        "(01. Indicadores Financieros, 02. Indicadores Operativos y 03. Inteligencia de Tiempo), garantizando cálculos "
        "consistentes independientemente del nivel de granularidad o filtro aplicado en el dashboard."
    )
    add_styled_table(
        doc,
        headers=["Medida DAX", "Carpeta", "Expresión DAX", "Valor Global"],
        rows=[
            ["Ventas Totales", "01. Indicadores Financieros", "SUM(FactInternetSales[SalesAmount])", "$29,358,677.22"],
            ["Costo Total", "01. Indicadores Financieros", "SUM(FactInternetSales[TotalProductCost])", "$17,277,793.58"],
            ["Utilidad Bruta", "01. Indicadores Financieros", "[Ventas Totales] - [Costo Total]", "$12,080,883.65"],
            ["Margen Bruto %", "01. Indicadores Financieros", "DIVIDE([Utilidad Bruta], [Ventas Totales], 0)", "41.15%"],
            ["Impuestos Totales", "01. Indicadores Financieros", "SUM(FactInternetSales[TaxAmt])", "$2,348,694.23"],
            ["Flete Total", "01. Indicadores Financieros", "SUM(FactInternetSales[Freight])", "$733,969.61"],
            ["Unidades Vendidas", "02. Indicadores Operativos", "SUM(FactInternetSales[OrderQuantity])", "60,398"],
            ["Total Ordenes", "02. Indicadores Operativos", "DISTINCTCOUNT(FactInternetSales[SalesOrderNumber])", "27,659"],
            ["Ticket Promedio", "02. Indicadores Operativos", "DIVIDE([Ventas Totales], [Total Ordenes], 0)", "$1,061.45"],
            ["Clientes Activos", "02. Indicadores Operativos", "DISTINCTCOUNT(FactInternetSales[CustomerKey])", "18,484"],
            ["Ventas Anio Anterior", "03. Inteligencia de Tiempo", "CALCULATE([Ventas Totales], SAMEPERIODLASTYEAR(DimDate[FullDateAlternateKey]))", "Serie YoY"],
            ["Crecimiento YoY %", "03. Inteligencia de Tiempo", "VAR Prev = [Ventas Anio Anterior] RETURN IF(NOT ISBLANK(Prev), DIVIDE([Ventas Totales] - Prev, Prev, 0))", "+179.87% (2013)"],
        ],
        col_widths=[1.35, 1.35, 2.85, 1.15],
    )
    add_figure(
        doc,
        "06_medidas_dax_vs.png",
        9,
        "Definición de medidas DAX y verificación en tiempo real sobre FactInternetSales en Visual Studio."
    )

    # 5.5 CONSTRUCCION DEL DASHBOARD EN POWER BI DESKTOP
    doc.add_page_break()
    add_sub_heading(doc, "5.5. Construya el dashboard en Power BI Desktop")
    add_body_p(
        doc,
        "En Microsoft Power BI Desktop se abrió, transformó y actualizó el proyecto APE6_Dashboard_FactInternetSales.pbip "
        "conectado a la instancia DESTROYER\\TABULAR (.\\tabular). La Figura 10 confirma la configuración activa "
        "del origen de datos; la Figura 11 evidencia el proceso de carga y pasos aplicados en el Editor de Power Query "
        "(6 consultas sobre las vistas dbo.vw_APE6_*); la Figura 12 muestra el cuadro Administrar relaciones con las "
        "5 relaciones estrella activas (* <- 1); la Figura 13 muestra el esquema en Vista de modelo; y la Figura 14 "
        "exhibe en Vista de tabla las 60,398 filas de FactInternetSales con formato Moneda ($#,0.00) y UtilidadLinea."
    )
    add_figure(
        doc,
        "07_powerbi_conexion_tabular.png",
        10,
        "Configuración de origen de datos activa en Power BI Desktop apuntando a la instancia .\\tabular."
    )
    add_figure(
        doc,
        "07b_powerbi_editor_power_query.png",
        11,
        "Proceso de carga y transformación en el Editor de Power Query mostrando las 6 consultas y los pasos aplicados "
        "(Origen -> Tabla sobre vw_APE6_FactInternetSales)."
    )
    add_figure(
        doc,
        "09a_powerbi_administrar_relaciones.png",
        12,
        "Diálogo Administrar relaciones en Power BI Desktop (Modelado) configurando las 5 relaciones activas (* <- 1) "
        "desde las dimensiones hacia FactInternetSales."
    )
    add_figure(
        doc,
        "08_powerbi_modelo_estrella.png",
        13,
        "Vista de modelo en Power BI Desktop mostrando FactInternetSales y sus 5 dimensiones en esquema estrella."
    )
    add_figure(
        doc,
        "09_powerbi_vista_tabla_factinternetsales.png",
        14,
        "Vista de tabla en Power BI Desktop: 60,398 filas de FactInternetSales, formato Moneda ($#,0.00), fechas yyyy-MM-dd y barra DAX de UtilidadLinea."
    )

    doc.add_page_break()
    add_body_p(
        doc,
        "Finalmente, se construyó un Dashboard de dos páginas orientado a la toma de decisiones comerciales: "
        "la Figura 15 evidencia el proceso de armado visual en el panel Visualizaciones -> Columnas asignando los "
        "atributos de DimProduct y las 7 medidas financieras/operativas de FactInternetSales al objeto visual tabular; "
        "la Página 1 ('1. Dashboard Ventas Internet', Figura 16) integra segmentadores por Año Calendario, Categoría "
        "y Región Comercial, 4 tarjetas KPI ($29,36 mill. en ventas, $12,08 mill. en utilidad, 41,15% de margen y "
        "28 mil órdenes), gráfico combinado de evolución mensual (2010–2014), comparativa por país, composición por "
        "segmento de precio y la matriz tabular completa. La Página 2 ('2. Clientes y Promociones', Figura 17) "
        "profundiza en Clientes Activos (18 mil), Unidades Vendidas (60 mil), Ticket Promedio ($1,06 mil), Impuestos "
        "($2,35 mill.), estacionalidad mensual, perfil demográfico y campañas promocionales con costos logísticos."
    )
    add_figure(
        doc,
        "10a_powerbi_configuracion_visual_dashboard.png",
        15,
        "Proceso de construcción de visuales en Power BI Desktop mostrando el objeto visual Tabla seleccionado con sus "
        "9 campos en Visualizaciones -> Columnas (DimProduct y medidas de FactInternetSales)."
    )
    add_figure(
        doc,
        "10_powerbi_dashboard_ejecutivo_p1.png",
        16,
        "Página 1 del Dashboard en Power BI Desktop ('1. Dashboard Ventas Internet'): KPIs, gráficos combinados/barras/columnas y análisis tabular detallado."
    )
    add_figure(
        doc,
        "11_powerbi_dashboard_clientes_promociones_p2.png",
        17,
        "Página 2 del Dashboard en Power BI Desktop ('2. Clientes y Promociones'): estacionalidad mensual, perfil demográfico y matriz tabular de promociones."
    )

    # =========================================================================
    # VI. RESULTADOS OBTENIDOS
    # =========================================================================
    doc.add_page_break()
    add_section_heading(doc, "VI. RESULTADOS OBTENIDOS")
    add_body_p(
        doc,
        "Conforme a los resultados esperados de la Guía APE 6, se entregó: (1) una estructura tabular completa "
        "sobre FactInternetSales y sus cinco dimensiones, y (2) un dashboard interactivo en Power BI Desktop que "
        "posibilita el análisis profesional de los datos tanto en forma tabular como en gráficas de alto impacto "
        "ejecutivo. La Tabla 5 resume los indicadores verificados directamente sobre los visuales del dashboard."
    )
    add_styled_table(
        doc,
        headers=["Dimensión / Segmento Analizado", "Órdenes", "Unidades", "Ventas Totales ($)", "Utilidad Bruta ($)", "Margen Bruto %"],
        rows=[
            ["Bikes (Categoría Líder)", "—", "15,205", "$28,318,144.65", "$11,505,796.50", "40.63%"],
            ["  — Road Bikes (Subcategoría #1)", "8,068", "8,068", "$14,520,584.04", "$5,537,299.70", "38.13%"],
            ["  — Mountain Bikes (Subcategoría #2)", "4,970", "4,970", "$9,952,759.56", "$4,513,624.11", "45.35%"],
            ["  — Touring Bikes (Subcategoría #3)", "2,167", "2,167", "$3,844,801.05", "$1,454,872.70", "37.84%"],
            ["Accessories (Mayor Margen)", "—", "36,092", "$700,759.96", "$438,674.57", "62.60%"],
            ["Clothing (Indumentaria)", "—", "9,101", "$339,772.61", "$136,412.58", "40.15%"],
            ["No Discount (Sin Promoción)", "27,119", "58,247", "$27,307,607.08", "$11,205,876.03", "41.04%"],
            ["Volume Discount 11 to 14", "2,075", "2,118", "$2,005,230.23", "$857,661.80", "42.77%"],
            ["TOTAL GLOBAL FactInternetSales", "27,659", "60,398", "$29,358,677.22", "$12,080,883.65", "41.15%"],
        ],
        col_widths=[2.15, 0.70, 0.75, 1.15, 1.15, 0.80],
    )

    # =========================================================================
    # VII. CONCLUSIONES
    # =========================================================================
    add_section_heading(doc, "VII. CONCLUSIONES")
    add_bullet(
        doc,
        "Prototipado ágil sobre estructura tabular: ",
        "La estructura tabular posibilita crear rápidamente prototipos de soluciones analíticas al centralizar "
        "relaciones estrella, formatos de presentación y 12 medidas DAX reutilizables directamente sobre "
        "FactInternetSales y sus cinco dimensiones."
    )
    add_bullet(
        doc,
        "Comprensión directa de hechos para la toma de decisiones: ",
        "Un análisis de los datos con Power BI facilita el entendimiento inmediato de los hechos sobre los que se "
        "requiere tomar decisiones; el tablero evidenció en segundos que Road Bikes y Mountain Bikes generan el "
        "83.36% de la facturación ($24.47M), que Estados Unidos y Australia lideran la demanda global (62.85%) y "
        "que Accessories alcanza la mayor rentabilidad porcentual (62.60%)."
    )
    add_bullet(
        doc,
        "Comunicación eficiente hacia las partes interesadas: ",
        "Power BI facilita compartir los resultados de manera eficiente a todos los grupos de interés gracias "
        "a su combinación de tarjetas KPI ejecutivas, segmentadores dinámicos, visuales combinados de tendencia "
        "y matrices tabulares auditables."
    )

    # =========================================================================
    # VIII. RECOMENDACIONES
    # =========================================================================
    add_section_heading(doc, "VIII. RECOMENDACIONES")
    add_bullet(
        doc,
        "Capacitación en tablas analíticas y gráficos complejos: ",
        "Aunque una vez familiarizado con el manejo de Power BI Desktop el diseño básico resulta sencillo e "
        "intuitivo, el dominio de tablas dinámicas/matrices multidimensionales, jerarquías de desglose y la "
        "creación de gráficos combinados complejos requiere un mayor conocimiento de modelado dimensional y DAX."
    )
    add_bullet(
        doc,
        "Separación de medidas explícitas y control de orden cronológico: ",
        "Configurar sistemáticamente SortByColumn en meses y períodos, mantener visibles únicamente los atributos "
        "funcionales ocultando claves técnicas (*Key) y verificar que las proyecciones de tablas PBIR permanezcan "
        "activas garantiza consistencia visual y exactitud numérica en futuras iteraciones del tablero."
    )

    # =========================================================================
    # IX. BIBLIOGRAFIA (REFERENCIAS OFICIALES DE LA GUIA APE 6)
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
    print("Documento Word APE 6 generado exitosamente en:", OUTPUT_DOCX)
    print(f"Resumen: {len(doc.paragraphs)} parrafos, {len(doc.tables)} tablas, {len(doc.inline_shapes)} imagenes incrustadas.")


if __name__ == "__main__":
    build_document()
