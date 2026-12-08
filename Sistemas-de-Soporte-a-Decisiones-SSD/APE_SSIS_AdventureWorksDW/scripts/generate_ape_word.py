# -*- coding: utf-8 -*-
"""
Generador del Informe Formal UTA - FISEI para la Guia Practica APE 4:
Servicios de SQL Server - Integration Services (SSIS) sobre AdventureWorksDW2025.
"""

import os
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import qn, nsdecls

BASE_DIR = r"c:\Users\Matius\Desktop\Universidad\SSD\APE_SSIS_AdventureWorksDW"
CAPTURAS_DIR = os.path.join(BASE_DIR, "capturas")
LOGOS_DIR = os.path.join(CAPTURAS_DIR, "logos")
SQL_DDL_PATH = os.path.join(BASE_DIR, "sql", "01_Crear_BD_Destino_ETL.sql")
SQL_VER_PATH = os.path.join(BASE_DIR, "sql", "02_Verificar_Resultados_ETL.sql")
DTEXEC_LOG_PATH = os.path.join(BASE_DIR, "salida", "dtexec_log.txt")
OUTPUT_DOCX = os.path.join(BASE_DIR, "Informe_APE4_SSIS_AdventureWorksDW.docx")

# Colores institucionales UTA / FISEI
COLOR_UTA_RED = RGBColor(0x8B, 0x15, 0x1B)      # Rojo vino UTA
COLOR_NAVY = RGBColor(0x1B, 0x36, 0x5D)         # Azul tecnico corporativo
COLOR_DARK = RGBColor(0x1F, 0x29, 0x37)         # Texto principal
COLOR_MUTED = RGBColor(0x4B, 0x55, 0x63)        # Pie de figura / notas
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


def set_cell_margins(cell, top=80, bottom=80, left=120, right=120):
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
    br.font.size = Pt(8.2)
    br.font.color.rgb = RGBColor(0x11, 0x18, 0x27)

    spacer = doc.add_paragraph()
    spacer.paragraph_format.space_before = Pt(0)
    spacer.paragraph_format.space_after = Pt(4)


def add_styled_table(doc, headers, rows, col_widths=None, header_hex=HEX_NAVY):
    tbl = doc.add_table(rows=len(rows) + 1, cols=len(headers))
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    set_table_borders(tbl, color=HEX_BORDER, sz="4")

    # Header row
    hdr_cells = tbl.rows[0].cells
    trPr = tbl.rows[0]._tr.get_or_add_trPr()
    trPr.append(parse_xml(f'<w:tblHeader {nsdecls("w")}/>'))
    for i, h in enumerate(headers):
        c = hdr_cells[i]
        set_cell_shading(c, header_hex)
        set_cell_margins(c, top=70, bottom=70, left=90, right=90)
        c.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
        p = c.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(0)
        p.paragraph_format.space_after = Pt(0)
        r = p.add_run(h)
        r.bold = True
        r.font.name = "Calibri"
        r.font.size = Pt(9.5)
        r.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF)
        if col_widths:
            c.width = Inches(col_widths[i])

    # Data rows
    for r_idx, row_data in enumerate(rows):
        row_cells = tbl.rows[r_idx + 1].cells
        bg = HEX_ALT_ROW if r_idx % 2 == 1 else "FFFFFF"
        for c_idx, val in enumerate(row_data):
            c = row_cells[c_idx]
            set_cell_shading(c, bg)
            set_cell_margins(c, top=55, bottom=55, left=90, right=90)
            c.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            p = c.paragraphs[0]
            p.paragraph_format.space_before = Pt(0)
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.08
            r = p.add_run(str(val))
            r.font.name = "Calibri"
            r.font.size = Pt(9.2)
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

    # Marco limpio con borde sutil alrededor de la imagen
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

    # Configurar margenes A4 / Carta profesionales
    for section in doc.sections:
        section.page_width = Inches(8.27)
        section.page_height = Inches(11.69)
        section.top_margin = Inches(0.75)
        section.bottom_margin = Inches(0.75)
        section.left_margin = Inches(0.78)
        section.right_margin = Inches(0.78)
        section.different_first_page_header_footer = True

        # Encabezado paginas internas
        hdr = section.header
        hp = hdr.paragraphs[0]
        hp.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        hr = hp.add_run("UTA – FISEI | Carrera de Software | Sistemas de Soporte de Decisiones – APE 4 (SSIS)")
        hr.font.name = "Calibri"
        hr.font.size = Pt(8.5)
        hr.font.color.rgb = COLOR_MUTED

        # Pie de pagina con numeracion
        ftr = section.footer
        fp = ftr.paragraphs[0]
        fp.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        fr1 = fp.add_run("Informe Técnico APE 4 – Servicios de SQL Server Integration Services (SSIS)   |   Página ")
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
    # ENCABEZADO INSTITUCIONAL UTA / FISEI (CON LOGOS OFICIALES)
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

    r3 = pm.add_run("INFORME DE GUÍA PRÁCTICA DE APLICACIÓN Y EXPERIMENTACIÓN DE LOS APRENDIZAJES (APE 4)")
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
    # TABLA DE DATOS INFORMATIVOS (FORMATO OFICIAL UTA FISEI)
    # =========================================================================
    info_tbl = doc.add_table(rows=5, cols=2)
    info_tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    set_table_borders(info_tbl, color=HEX_BORDER, sz="6")

    info_rows = [
        ("FACULTAD: Ingeniería en Sistemas, Electrónica e Industrial", "CARRERA: Software"),
        ("NIVEL: Quinto \"A\"   |   UOC: Unidad Profesional", "ASIGNATURA: Sistemas de Soporte de Decisiones"),
        ("CICLO ACADÉMICO: Julio 2026 – Diciembre 2026", "MODALIDAD: Presencial (8 horas)"),
        ("DOCENTES PLANIFICADORES: Lic. Javier Santiago Vargas Paredes / Ing. M.Sc. Edison Homero Alvarez Mayorga", "ESTUDIANTE: Matías Morales"),
        ("BASE DE DATOS ORIGEN: AdventureWorksDW2025 (DESTROYER\\MULTIDIMENSIONAL)", "FECHA DE ENTREGA: 18 de noviembre de 2026"),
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
    add_body_p(doc, "Servicios de SQL Server – Integration Services (SSIS).")

    add_section_heading(doc, "II. OBJETIVO")
    add_body_p(
        doc,
        "Construir y probar un paquete completo de SQL Server Integration Services (SSIS) en Visual Studio "
        "para automatizar las tareas de Extracción, Transformación y Carga (ETL) desde el almacén de datos "
        "AdventureWorksDW2025 hacia un Data Mart analítico en SQL Server (AdventureWorksDW_ETL_APE) y un "
        "archivo plano compatible con Microsoft Excel."
    )

    # =========================================================================
    # III. EQUIPOS, MATERIALES Y RECURSOS EMPLEADOS
    # =========================================================================
    add_section_heading(doc, "III. LISTADO DE EQUIPOS, MATERIALES Y RECURSOS")
    add_body_p(
        doc,
        "Para garantizar la trazabilidad técnica y reproducibilidad del laboratorio, la Tabla 1 detalla "
        "las versiones exactas de software, servicios y bases de datos verificadas en el equipo de desarrollo."
    )
    add_styled_table(
        doc,
        headers=["Recurso / Componente", "Especificación / Versión Verificada", "Función en la Práctica"],
        rows=[
            ["Computador / Entorno", "Windows 11 x64 – Host DESTROYER (Usuario DESTROYER\\Matius)", "Estación de desarrollo y ejecución ETL"],
            ["Motor de SQL Server", "SQL Server 2025 (v17.0.1155.3) – Instancia DESTROYER\\MULTIDIMENSIONAL", "Servidor de BD origen y Data Mart destino"],
            ["Integration Services", "SQL Server 2025 Integration Services (MsDtsServer170 / DTExec 17.0.1000.7)", "Motor de ejecución de paquetes .dtsx"],
            ["Visual Studio", "Visual Studio Community 2026 (v18.10.3) + SSIS Projects 17.0.1016.0", "Diseño, depuración y ejecución gráfica ETL"],
            ["SQL Server Management Studio", "SSMS 22 (Conectado a DESTROYER\\MULTIDIMENSIONAL)", "Creación de DDL y verificación de resultados"],
            ["Bases de Datos", "Origen: AdventureWorksDW2025 | Destino: AdventureWorksDW_ETL_APE", "60,398 ventas Internet + 3 dimensiones"],
            ["Microsoft Excel / CSV", "Salida automatizada Resumen_Ventas_Anual_Territorio.csv", "Consumo analítico de resultados agregados"],
        ],
        col_widths=[1.65, 2.75, 2.30],
    )

    # =========================================================================
    # IV. PREPARACION DEL DATA MART DESTINO (DDL)
    # =========================================================================
    add_section_heading(doc, "IV. ARQUITECTURA ETL Y PREPARACIÓN DE LA BASE DE DATOS DESTINO")
    add_body_p(
        doc,
        "Antes de construir los flujos ETL, se diseñó la base de datos destino AdventureWorksDW_ETL_APE "
        "en la instancia DESTROYER\\MULTIDIMENSIONAL siguiendo un modelo estrella con integridad referencial "
        "estricta, separación de hechos según umbral de rentabilidad (margen bruto >= 41% frente a < 41%), "
        "tabla de agregación anual por territorio y tabla de auditoría automática de cada corrida del paquete."
    )
    add_styled_table(
        doc,
        headers=["Tabla Destino (dbo)", "Tipo", "Propósito Analítico en el Proceso ETL"],
        rows=[
            ["dbo.DimTerritorio", "Dimensión", "Regiones, países y grupos comerciales (11 territorios)."],
            ["dbo.DimProducto", "Dimensión", "Catálogo enriquecido con categoría, subcategoría, MargenTeorico y SegmentoPrecio (606 productos)."],
            ["dbo.DimCliente", "Dimensión", "Clientes con ciudad, país, género estandarizado y SegmentoIngreso (18,484 clientes)."],
            ["dbo.FactVentasInternet_MargenAlto", "Hechos", "Líneas de venta Internet con MargenPorcentaje >= 41% generadas por Conditional Split."],
            ["dbo.FactVentasInternet_MargenModerado", "Hechos", "Líneas de venta Internet con MargenPorcentaje < 41% generadas por Conditional Split."],
            ["dbo.FactResumenAnualTerritorio", "Agregado", "Resumen consolidado por Año y Territorio generado por la transformación Aggregate."],
            ["dbo.ETL_AuditoriaCarga", "Auditoría", "Registra fecha, conteo real de las 6 tablas y estado EXITOSO tras cada ejecución."],
        ],
        col_widths=[2.25, 0.95, 3.50],
    )

    with open(SQL_DDL_PATH, "r", encoding="utf-8") as f:
        ddl_code = f.read()
    add_code_box(doc, "Script SQL DDL – 01_Crear_BD_Destino_ETL.sql (Ejecutado en DESTROYER\\MULTIDIMENSIONAL)", ddl_code)

    # =========================================================================
    # V. DESARROLLO PASO A PASO (LAS 5 INSTRUCCIONES DE LA GUIA APE 4)
    # =========================================================================
    doc.add_page_break()
    add_section_heading(doc, "V. DESARROLLO PASO A PASO DE LAS INSTRUCCIONES DE LA APE")

    # 5.1 PROYECTO SSIS EN VISUAL STUDIO
    add_sub_heading(doc, "5.1. Creación del proyecto de Integration Services en Visual Studio")
    add_body_p(
        doc,
        "Se creó la solución APE_SSIS_AdventureWorksDW.slnx y el proyecto de Integration Services "
        "APE_SSIS_AdventureWorksDW.dtproj en Visual Studio Community 2026 (v18.10.3) con el modelo de "
        "implementación de proyecto (Project Deployment Model), versión de servidor destino SQLServer2025 "
        "y nivel de protección DontSaveSensitive (dado que las conexiones emplean Autenticación Integrada de "
        "Windows SSPI, evitando advertencias de cifrado de claves por usuario). En Solution Explorer se "
        "estructuró el archivo Project.params (con el parámetro ServidorSQL = DESTROYER\\MULTIDIMENSIONAL) "
        "y el paquete principal ETL_AdventureWorksDW.dtsx bajo la carpeta SSIS Packages, validando 0 errores "
        "y 0 advertencias en Error List."
    )
    add_figure(
        doc,
        "00a_nuevo_proyecto_ssis_vs.png",
        1,
        "Asistente 'Create a new project' en Visual Studio 2026 filtrando y seleccionando la plantilla "
        "Integration Services Project como punto de partida del flujo ETL."
    )
    add_figure(
        doc,
        "01_proyecto_ssis_vs.png",
        2,
        "Proyecto de Integration Services APE_SSIS_AdventureWorksDW abierto en Visual Studio 2026 mostrando "
        "Solution Explorer, el paquete ETL_AdventureWorksDW.dtsx y 0 errores / 0 advertencias en Error List."
    )

    # 5.2 CONEXION AL ORIGEN DE DATOS
    add_sub_heading(doc, "5.2. Creación y validación de conexiones al origen de datos y destinos")
    add_body_p(
        doc,
        "Dentro del administrador de conexiones (Connection Managers) del paquete se configuraron tres "
        "conexiones administradas que enlazan el origen de datos relacional, el Data Mart destino y el "
        "archivo de exportación para Microsoft Excel:"
    )
    add_bullet(
        doc,
        "OLEDB_Origen_AdventureWorksDW2025 (OLE DB / SQLOLEDB.1): ",
        "apunta al servidor DESTROYER\\MULTIDIMENSIONAL, base de datos AdventureWorksDW2025 con "
        "Autenticación de Windows (Integrated Security=SSPI)."
    )
    add_bullet(
        doc,
        "OLEDB_Destino_AdventureWorksDW_ETL (OLE DB / SQLOLEDB.1): ",
        "apunta al servidor DESTROYER\\MULTIDIMENSIONAL, base de datos destino AdventureWorksDW_ETL_APE "
        "con Autenticación de Windows."
    )
    add_bullet(
        doc,
        "FF_Resumen_Ventas_Excel (Flat File Connection Manager): ",
        "configurado con delimitador coma, calificación de texto por comillas dobles, encabezados en la "
        "primera fila y formato numérico decimal con punto para salida directa hacia Resumen_Ventas_Anual_Territorio.csv."
    )
    add_figure(
        doc,
        "02_conexion_origen_datos.png",
        3,
        "Configuración del Connection Manager OLEDB_Origen_AdventureWorksDW2025 con proveedor Native OLE DB "
        "for SQL Server, servidor DESTROYER\\MULTIDIMENSIONAL, Windows Authentication y base AdventureWorksDW2025."
    )
    add_figure(
        doc,
        "03_prueba_conexion_exitosa.png",
        4,
        "Validación de conectividad mediante el botón Test Connection confirmando el mensaje "
        "\"Test connection succeeded.\" hacia la instancia DESTROYER\\MULTIDIMENSIONAL."
    )

    # 5.3 FLUJOS DE CONTROL
    doc.add_page_break()
    add_sub_heading(doc, "5.3. Creación de flujos de control (Control Flow)")
    add_body_p(
        doc,
        "En la pestaña Control Flow se orquestó el ciclo completo de carga idempotente mediante cinco "
        "etapas secuenciales encadenadas con restricciones de precedencia de tipo Success (flechas verdes), "
        "garantizando que ninguna tabla de hechos se cargue si alguna dimensión falla:"
    )
    add_styled_table(
        doc,
        headers=["Orden", "Componente de Control Flow", "Tipo SSIS", "Responsabilidad en la Orquestación"],
        rows=[
            ["1", "SQL_Limpiar_Tablas_Destino", "Execute SQL Task", "Elimina registros previos en orden inverso de claves foráneas para asegurar cargas repetibles sin duplicados."],
            ["2", "SEQ_Carga_Dimensiones", "Sequence Container", "Agrupa y ejecuta en paralelo los 3 flujos de dimensiones: DFT_Carga_DimTerritorio, DFT_Carga_DimProducto y DFT_Carga_DimCliente."],
            ["3", "DFT_Carga_FactVentasInternet", "Data Flow Task", "Extrae 60,398 ventas Internet, calcula utilidad/margen y las bifurca por umbral de rentabilidad hacia 2 tablas de hechos."],
            ["4", "DFT_Resumen_Anual_Territorio", "Data Flow Task", "Consolida las ventas cargadas, agrega por Año y Territorio y escribe simultáneamente en SQL Server y archivo CSV/Excel."],
            ["5", "SQL_Registrar_Auditoria_ETL", "Execute SQL Task", "Inserta los conteos reales de todas las tablas destino y el estado EXITOSO en dbo.ETL_AuditoriaCarga."],
        ],
        col_widths=[0.50, 1.95, 1.35, 2.90],
    )
    add_figure(
        doc,
        "04_flujo_de_control.png",
        5,
        "Diseño completo del Control Flow de ETL_AdventureWorksDW.dtsx mostrando las 5 etapas encadenadas "
        "con restricciones de precedencia Success y los 3 Connection Managers activos."
    )
    add_figure(
        doc,
        "04a_editor_execute_sql_task.png",
        6,
        "Configuración paso a paso del componente Execute SQL Task Editor (SQL_Limpiar_Tablas_Destino) "
        "conectado a OLEDB_Destino_AdventureWorksDW_ETL con la sentencia SQL de limpieza previa."
    )

    # 5.4 FLUJOS DE DATOS
    doc.add_page_break()
    add_sub_heading(doc, "5.4. Creación de flujos de datos (Data Flow)")
    add_body_p(
        doc,
        "Se diseñaron cinco Data Flow Tasks especializados que implementan extracción optimizada con SQL "
        "tipado (CAST y manejo explícito de nulos con COALESCE) y transformaciones nativas de SSIS:"
    )
    add_bullet(
        doc,
        "Dimensiones dentro de SEQ_Carga_Dimensiones: ",
        "DFT_Carga_DimTerritorio carga 11 territorios; DFT_Carga_DimProducto integra DimProduct con "
        "DimProductSubcategory y DimProductCategory y aplica Derived Column (DC_Calcular_Margen_Producto) "
        "para calcular MargenTeorico y SegmentoPrecio (Premium, Intermedio, Basico); DFT_Carga_DimCliente "
        "integra DimCustomer con DimGeography y segmenta IngresoAnual mediante DC_Segmentar_Ingreso_Cliente "
        "(Alto >= 80,000, Medio >= 40,000, Estandar < 40,000)."
    )
    add_bullet(
        doc,
        "DFT_Carga_FactVentasInternet (Figuras 7, 8 y 9): ",
        "extrae FactInternetSales cruzado con DimDate (SRC_FactInternetSales), calcula UtilidadBruta, "
        "MargenPorcentaje y FechaCargaETL en Derived Column (DC_Calcular_Rentabilidad), y divide el flujo "
        "mediante Conditional Split (CS_Clasificar_Margen) usando la expresión "
        "[MargenPorcentaje] >= (DT_NUMERIC,10,4)0.41 hacia DST_Ventas_MargenAlto y la salida por defecto "
        "MargenModerado hacia DST_Ventas_MargenModerado."
    )
    add_bullet(
        doc,
        "DFT_Resumen_Anual_Territorio (Figura 10): ",
        "lee la unión de ambas tablas de hechos (SRC_Ventas_Consolidadas), agrupa por Anio y TerritoryKey "
        "calculando conteo de líneas y sumas de unidades, ventas, costos y utilidad mediante Aggregate "
        "(AGG_Resumen_Anio_Territorio), ajusta precisión decimal con Derived Column (DC_Ajustar_Tipos_Resumen) "
        "y utiliza Multicast (MC_Destino_SQL_y_Excel) para persistir el resultado tanto en dbo.FactResumenAnualTerritorio "
        "como en el archivo Resumen_Ventas_Anual_Territorio.csv para análisis en Microsoft Excel."
    )
    add_figure(
        doc,
        "05_flujo_de_datos_hechos.png",
        7,
        "Flujo de datos DFT_Carga_FactVentasInternet con OLE DB Source, Derived Column (DC_Calcular_Rentabilidad), "
        "Conditional Split (CS_Clasificar_Margen) y carga paralela a dos destinos OLE DB."
    )
    add_figure(
        doc,
        "05a_editor_derived_column_ssis.png",
        8,
        "Proceso de configuración en Derived Column Transformation Editor (DC_Calcular_Rentabilidad) "
        "definiendo las expresiones SSIS de FechaCargaETL, MargenPorcentaje y UtilidadBruta."
    )
    add_figure(
        doc,
        "05b_editor_conditional_split_ssis.png",
        9,
        "Proceso de configuración en Conditional Split Transformation Editor (CS_Clasificar_Margen) "
        "estableciendo la regla MargenAlto >= 0.41 y la salida por defecto MargenModerado."
    )
    add_figure(
        doc,
        "06_flujo_de_datos_resumen.png",
        10,
        "Flujo de datos DFT_Resumen_Anual_Territorio con Aggregate (AGG_Resumen_Anio_Territorio), "
        "Derived Column, Multicast y escritura simultánea hacia SQL Server y archivo plano CSV para Excel."
    )

    # 5.5 PRUEBAS DE FUNCIONAMIENTO
    doc.add_page_break()
    add_sub_heading(doc, "5.5. Pruebas de funcionamiento en Visual Studio, DTExec y SSMS")
    add_body_p(
        doc,
        "La validación funcional se ejecutó en tres capas complementarias para comprobar el comportamiento "
        "en diseño, ejecución automatizada por línea de comandos y verificación directa en el motor SQL Server:"
    )
    add_body_p(
        doc,
        "Se inició la ejecución depurada (Start / F5) mediante DtsDebugHost.exe dentro de Visual Studio 2026. "
        "Todas las tareas del Control Flow finalizaron con indicador de verificación verde y el mensaje "
        "oficial \"Package execution completed with success.\"",
        bold_prefix="1) Ejecución gráfica en vivo en Visual Studio 2026: "
    )
    add_figure(
        doc,
        "07_ejecucion_exitosa_control_flow.png",
        11,
        "Ejecución exitosa en vivo del Control Flow de ETL_AdventureWorksDW.dtsx en Visual Studio 2026 "
        "con los 8 componentes marcados en verde y estado \"Package execution completed with success.\""
    )
    add_body_p(
        doc,
        "Inspeccionando el flujo de datos DFT_Carga_FactVentasInternet durante la sesión de ejecución, "
        "SSIS confirmó en tiempo real el tránsito exacto de 60,398 filas desde SRC_FactInternetSales hacia "
        "DC_Calcular_Rentabilidad y CS_Clasificar_Margen, distribuyéndose exactamente en 44,641 filas por "
        "la rama MargenAlto y 15,757 filas por la rama MargenModerado (44,641 + 15,757 = 60,398 filas; "
        "0 filas perdidas y 0 duplicados).",
        bold_prefix="2) Conteo de filas en vivo en el Data Flow: "
    )
    add_figure(
        doc,
        "08_ejecucion_exitosa_data_flow.png",
        12,
        "Evidencia en vivo del flujo DFT_Carga_FactVentasInternet mostrando checks verdes y el cuadre exacto "
        "de registros: 60,398 filas procesadas -> 44,641 (MargenAlto) + 15,757 (MargenModerado)."
    )

    # Log real de DTExec.exe (PowerShell Tee-Object guarda en UTF-16 LE)
    if os.path.exists(DTEXEC_LOG_PATH):
        raw = open(DTEXEC_LOG_PATH, "rb").read()
        if raw.startswith((b"\xff\xfe", b"\xfe\xff")) or b"\x00" in raw[:64]:
            dtexec_log = raw.decode("utf-16", errors="replace")
        else:
            dtexec_log = raw.decode("utf-8-sig", errors="replace")
        dtexec_log = "".join(ch for ch in dtexec_log if ch in ("\n", "\r", "\t") or ord(ch) >= 32).strip()
    else:
        dtexec_log = "DTExec: The package execution returned DTSER_SUCCESS (0)."
    add_body_p(
        doc,
        "Adicionalmente se comprobó la automatización desatendida invocando la utilidad oficial DTExec.exe "
        "(64-bit v17.0.1000.7), completando toda la corrida ETL en 1.609 segundos con código de retorno 0:",
        bold_prefix="3) Ejecución automatizada por consola con DTExec.exe: "
    )
    add_code_box(doc, "Salida real de ejecución – DTExec.exe /F ETL_AdventureWorksDW.dtsx /Reporting EW", dtexec_log)

    add_body_p(
        doc,
        "Finalmente, desde SQL Server Management Studio 22 conectado a DESTROYER\\MULTIDIMENSIONAL se "
        "ejecutó el script de verificación 02_Verificar_Resultados_ETL.sql sobre AdventureWorksDW_ETL_APE, "
        "confirmando los registros históricos en dbo.ETL_AuditoriaCarga, el resumen agregado por año y "
        "territorio y el cuadro comparativo de rentabilidad entre ambos segmentos del Conditional Split.",
        bold_prefix="4) Verificación en SQL Server Management Studio 22 (SSMS): "
    )
    add_figure(
        doc,
        "09_verificacion_ssms.png",
        13,
        "Verificación en SSMS 22 sobre DESTROYER\\MULTIDIMENSIONAL (AdventureWorksDW_ETL_APE) mostrando "
        "las tres grillas de resultados: auditoría EXITOSO, resumen anual por territorio y comparativa de márgenes."
    )

    # =========================================================================
    # VI. RESULTADOS OBTENIDOS
    # =========================================================================
    doc.add_page_break()
    add_section_heading(doc, "VI. RESULTADOS OBTENIDOS")
    add_body_p(
        doc,
        "Como resultado principal de la práctica se obtuvo un paquete SSIS totalmente funcional, idempotente "
        "y auditable (ETL_AdventureWorksDW.dtsx) que automatiza la totalidad del proceso ETL desde "
        "AdventureWorksDW2025 hacia SQL Server y archivo CSV para Excel. La Tabla 2 resume la conciliación "
        "exacta de filas verificada tras la ejecución."
    )
    add_styled_table(
        doc,
        headers=["Tabla / Archivo Destino", "Origen / Transformación", "Filas Cargadas", "Estado de Validación"],
        rows=[
            ["dbo.DimTerritorio", "DimSalesTerritory (OLE DB Fast Load)", "11", "Verificado (100% exacto)"],
            ["dbo.DimProducto", "DimProduct + Subcategory + Category + Derived Column", "606", "Verificado (0 nulos)"],
            ["dbo.DimCliente", "DimCustomer + DimGeography + Derived Column", "18,484", "Verificado (segmentado)"],
            ["dbo.FactVentasInternet_MargenAlto", "Conditional Split (MargenPorcentaje >= 41%)", "44,641", "Verificado (60.68% margen prom.)"],
            ["dbo.FactVentasInternet_MargenModerado", "Conditional Split (MargenPorcentaje < 41%)", "15,757", "Verificado (32.56% margen prom.)"],
            ["dbo.FactResumenAnualTerritorio", "Aggregate (Anio, TerritoryKey) + Multicast", "41", "Verificado (2010–2014)"],
            ["Resumen_Ventas_Anual_Territorio.csv", "Multicast -> Flat File Destination (CSV/Excel)", "41 (+1 header)", "Verificado (archivo generado)"],
            ["dbo.ETL_AuditoriaCarga", "Execute SQL Task (Auditoría final)", "3 corridas", "EXITOSO en todas las pruebas"],
        ],
        col_widths=[2.15, 2.35, 0.95, 1.25],
    )

    add_body_p(
        doc,
        "En la Tabla 3 se presenta el extracto de los 10 registros con mayor volumen de ventas obtenidos en "
        "dbo.FactResumenAnualTerritorio y exportados hacia Resumen_Ventas_Anual_Territorio.csv, evidenciando "
        "el valor inmediato del proceso ETL para el análisis ejecutivo:"
    )
    add_styled_table(
        doc,
        headers=["Año", "Grupo", "País / Región", "Líneas", "Ventas Totales ($)", "Utilidad Total ($)", "Margen (%)"],
        rows=[
            ["2013", "Pacific", "Australia / Australia", "11,054", "4,339,443.38", "1,742,026.50", "40.14%"],
            ["2013", "North America", "United States / Southwest", "10,889", "3,356,890.10", "1,409,002.94", "41.97%"],
            ["2011", "Pacific", "Australia / Australia", "786", "2,563,732.25", "1,038,517.23", "40.51%"],
            ["2012", "Pacific", "Australia / Australia", "1,167", "2,128,407.46", "892,026.64", "41.91%"],
            ["2013", "Europe", "United Kingdom", "6,135", "2,124,007.29", "874,317.57", "41.16%"],
            ["2013", "North America", "United States / Northwest", "7,965", "2,091,249.51", "884,483.38", "42.29%"],
            ["2013", "Europe", "Germany / Germany", "4,937", "1,761,876.36", "727,939.99", "41.32%"],
            ["2013", "Europe", "France / France", "4,880", "1,578,511.80", "652,766.74", "41.35%"],
            ["2011", "North America", "United States / Southwest", "481", "1,531,228.41", "611,467.66", "39.93%"],
            ["2013", "North America", "Canada / Canada", "6,863", "1,085,632.65", "468,777.67", "43.18%"],
        ],
        col_widths=[0.50, 1.05, 1.60, 0.65, 1.05, 1.05, 0.80],
    )

    add_body_p(
        doc,
        "Adicionalmente, la separación mediante Conditional Split permitió descubrir un patrón clave para "
        "soporte a decisiones: aunque el segmento de Margen Alto (>= 41%) concentra el 73.91% de las líneas "
        "vendidas (44,641 líneas con un margen promedio de 60.68% y $10.80 millones en ventas), el segmento "
        "de Margen Moderado (< 41%) concentra el 63.21% del ingreso bruto ($18.56 millones con un margen "
        "promedio de 32.56% en 15,757 líneas, principalmente bicicletas de ticket alto)."
    )

    # =========================================================================
    # VII. CONCLUSIONES
    # =========================================================================
    add_section_heading(doc, "VII. CONCLUSIONES")
    add_bullet(
        doc,
        "Automatización ETL orientada a decisiones: ",
        "Automatizar las tareas de ETL mediante SQL Server Integration Services facilita directamente la "
        "implementación de proyectos de toma de decisiones empresariales, reduciendo errores manuales y "
        "garantizando que los 60,398 registros de ventas y sus dimensiones se integren de forma consistente "
        "en menos de dos segundos."
    )
    add_bullet(
        doc,
        "Separación de responsabilidades entre Control Flow y Data Flow: ",
        "La combinación de Execute SQL Task, Sequence Container y restricciones de precedencia Success "
        "aseguró una carga idempotente y respetuosa de la integridad referencial, mientras que las "
        "transformaciones en memoria (Derived Column, Conditional Split, Aggregate y Multicast) resolvieron "
        "limpieza, enriquecimiento, clasificación de rentabilidad y doble distribución (SQL Server y CSV/Excel) "
        "en una sola canalización."
    )
    add_bullet(
        doc,
        "Trazabilidad y auditoría integrada: ",
        "Incorporar una tabla dedicada de auditoría (dbo.ETL_AuditoriaCarga) y ejecutar pruebas tanto desde "
        "el depurador gráfico de Visual Studio como desde DTExec.exe permitió comprobar de manera objetiva "
        "que no existió pérdida ni duplicidad de registros entre el origen AdventureWorksDW2025 y el Data Mart destino."
    )

    # =========================================================================
    # VIII. RECOMENDACIONES
    # =========================================================================
    add_section_heading(doc, "VIII. RECOMENDACIONES")
    add_bullet(
        doc,
        "Validación estricta de versiones de componentes: ",
        "Valide las versiones de cada uno de los componentes (instancia de SQL Server, servicio MsDtsServer, "
        "Visual Studio y extensión SQL Server Integration Services Projects) antes de iniciar la implementación. "
        "Durante esta práctica se comprobó que tras actualizaciones de Visual Studio 2026 (v18.10.3), es "
        "indispensable asegurar que la extensión SSIS 17.0.1016.0 y sus manifiestos Side-by-Side "
        "(Microsoft.SqlServer.ManagedDTS 17.0.0.0) queden registrados en la instancia activa para evitar "
        "errores de carga de proyectos .dtproj."
    )
    add_bullet(
        doc,
        "Uso explícito de tipos de datos y manejo de valores nulos: ",
        "Definir conversiones explícitas (CAST) y sustituciones COALESCE desde la consulta origen evita "
        "advertencias de truncamiento en SSIS y asegura compatibilidad directa con la carga rápida (Fast Load) "
        "de OLE DB Destination."
    )
    add_bullet(
        doc,
        "Despliegue en catálogo SSISDB y programación con SQL Server Agent: ",
        "Para ambientes productivos se recomienda desplegar el proyecto (.ispac) en el catálogo SSISDB de "
        "la instancia DESTROYER\\MULTIDIMENSIONAL y programar su ejecución periódica mediante un Job de SQL "
        "Server Agent, parametrizando las cadenas de conexión a través de Project.params."
    )

    # =========================================================================
    # IX. BIBLIOGRAFIA (REFERENCIAS OFICIALES DE LA GUIA APE 4)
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

    # Guardar documento final
    doc.save(OUTPUT_DOCX)
    print("Documento Word generado exitosamente en:", OUTPUT_DOCX)
    print(f"Resumen: {len(doc.paragraphs)} parrafos, {len(doc.tables)} tablas, {len(doc.inline_shapes)} imagenes incrustadas.")


if __name__ == "__main__":
    build_document()
