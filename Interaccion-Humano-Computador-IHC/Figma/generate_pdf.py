import os
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle
from reportlab.lib.enums import TA_JUSTIFY, TA_LEFT, TA_CENTER
from reportlab.lib import colors

def create_pdf(filepath):
    doc = SimpleDocTemplate(filepath, pagesize=A4,
                            rightMargin=40, leftMargin=40,
                            topMargin=40, bottomMargin=40)
    
    styles = getSampleStyleSheet()
    
    # Custom styles
    title_style = ParagraphStyle(
        name='TitleStyle',
        parent=styles['Heading1'],
        fontName='Helvetica-Bold',
        fontSize=18,
        spaceAfter=20,
        alignment=TA_CENTER
    )
    
    heading_style = ParagraphStyle(
        name='HeadingStyle',
        parent=styles['Heading2'],
        fontName='Helvetica-Bold',
        fontSize=14,
        spaceBefore=15,
        spaceAfter=10,
        textColor=colors.HexColor('#2F6FED')
    )
    
    subheading_style = ParagraphStyle(
        name='SubHeadingStyle',
        parent=styles['Heading3'],
        fontName='Helvetica-Bold',
        fontSize=12,
        spaceBefore=10,
        spaceAfter=5
    )
    
    body_style = ParagraphStyle(
        name='BodyStyle',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=10,
        spaceAfter=8,
        alignment=TA_JUSTIFY,
        leading=14
    )

    bullet_style = ParagraphStyle(
        name='BulletStyle',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=10,
        spaceAfter=5,
        bulletIndent=10,
        leftIndent=20,
        leading=14
    )

    elements = []
    
    # Title
    elements.append(Paragraph("TUTORÍA FÁCIL UTA", title_style))
    elements.append(Paragraph("Entregable 4: Decisiones de Diseño y Guía de Estilo", title_style))
    elements.append(Spacer(1, 20))
    
    # Section 1
    elements.append(Paragraph("1. Tabla de Decisiones de Diseño (HCI)", heading_style))
    elements.append(Paragraph("La siguiente tabla documenta las decisiones de diseño tomadas para resolver los problemas planteados, aplicando conceptos formales de Interacción Humano-Computador (IHC) y referenciando las evidencias del caso (E1-E10).", body_style))
    
    data = [
        ['Concepto', 'Decisión y Justificación', 'Evidencia'],
        ['Metáfora', Paragraph("Se utilizan metáforas del mundo real como 'Calendario', 'Agenda' y 'Tarjeta de Cita' (con iconos representativos). Esto aprovecha el modelo mental existente de los estudiantes sobre cómo agendar y visualizar compromisos académicos, reduciendo el esfuerzo cognitivo.", body_style), 'E9'],
        ['Affordance y mapeo', Paragraph("Los horarios disponibles se presentan como botones con bordes definidos (affordance interactivo). La ubicación de los botones y la retroalimentación visual al tocarlos (cambio a color azul sólido con check) establece un mapeo claro entre la acción de tocar y el resultado de seleccionar un turno.", body_style), 'E3, E9'],
        ['Manipulación directa', Paragraph("La reprogramación y selección se realizan actuando directamente sobre los objetos visuales (tarjetas de horario y botones visibles en el flujo), en lugar de requerir que el usuario llene formularios complejos en pantallas separadas.", body_style), 'E10'],
        ['Retroalimentación', Paragraph("Se utilizan mensajes de estado (Status Banners) para confirmar acciones (ej. spinner de 'Confirmando...', y banner verde de 'Tutoría confirmada'). Esto reduce la incertidumbre en conexiones lentas y asegura que la confirmación no sea ambigua.", body_style), 'E3, E5, E8'],
        ['Carga cognitiva', Paragraph("Se implementó un flujo dividido en 4 pasos claros, limitando las opciones presentadas a la vez. El sistema recuerda los datos seleccionados y los resume en una tarjeta final, basándose en el principio de reconocimiento sobre recuerdo.", body_style), 'E4, E5'],
        ['Leyes de Gestalt', Paragraph("<b>1. Proximidad:</b> Los datos de la cita (fecha, hora, docente) están agrupados en una sola tarjeta, comunicando que pertenecen al mismo evento.<br/><b>2. Semejanza:</b> Todos los botones de acción principal comparten el mismo estilo y color (azul #2F6FED).<br/><b>3. Figura-Fondo:</b> Se utiliza un fondo blanco (#FFFFFF) con elementos en gris claro/azul para que el contenido principal destaque claramente.", body_style), 'Diseño'],
        ['Riesgo cultural /\nAccesibilidad', Paragraph("Se garantiza que ningún estado dependa exclusivamente del color. Los estados de error y éxito siempre combinan Color + Ícono (✕ o ✓) + Etiqueta textual visible ('No disponible' o 'Confirmado') para asistir a usuarios con dificultades visuales.", body_style), 'E2, E9']
    ]
    
    table = Table(data, colWidths=[90, 360, 65])
    table.setStyle(TableStyle([
        ('BACKGROUND', (0,0), (2,0), colors.HexColor('#2F6FED')),
        ('TEXTCOLOR', (0,0), (2,0), colors.whitesmoke),
        ('ALIGN', (0,0), (2,0), 'CENTER'),
        ('FONTNAME', (0,0), (2,0), 'Helvetica-Bold'),
        ('FONTSIZE', (0,0), (2,0), 11),
        ('BOTTOMPADDING', (0,0), (2,0), 10),
        ('TOPPADDING', (0,0), (2,0), 10),
        ('BACKGROUND', (0,1), (-1,-1), colors.white),
        ('GRID', (0,0), (-1,-1), 1, colors.HexColor('#E2E8F0')),
        ('VALIGN', (0,0), (-1,-1), 'MIDDLE'),
        ('ALIGN', (2,1), (2,-1), 'CENTER'),
        ('ALIGN', (0,1), (0,-1), 'CENTER'),
        ('FONTNAME', (0,1), (0,-1), 'Helvetica-Bold'),
        ('FONTSIZE', (0,1), (0,-1), 9),
    ]))
    
    elements.append(table)
    elements.append(Spacer(1, 20))
    
    # Section 2
    elements.append(Paragraph("2. Guía de Estilo Formalizada", heading_style))
    elements.append(Paragraph("El siguiente estándar visual garantiza la coherencia, accesibilidad y usabilidad a lo largo de las 4 pantallas del sistema.", body_style))
    
    # Typography
    elements.append(Paragraph("Tipografía", subheading_style))
    elements.append(Paragraph("Familia principal: <b>Inter</b> (o sans-serif equivalente).", body_style))
    elements.append(Paragraph("• Título H1: 20px, Bold.", bullet_style))
    elements.append(Paragraph("• Subtítulo H2: 16px, SemiBold.", bullet_style))
    elements.append(Paragraph("• Cuerpo de texto: 14px, Regular.", bullet_style))
    elements.append(Paragraph("• Auxiliar / Captions: 12px, Regular, color gris (#6B6B6B).", bullet_style))
    
    # Colors
    elements.append(Paragraph("Color y Accesibilidad", subheading_style))
    elements.append(Paragraph("• Acción principal: #2F6FED (Azul).", bullet_style))
    elements.append(Paragraph("• Fondo: #FFFFFF (Blanco).", bullet_style))
    elements.append(Paragraph("• Texto principal: #1A1A1A (Gris casi negro).", bullet_style))
    elements.append(Paragraph("• Éxito / Confirmado: #1E9E5A (Verde) — Obligatorio acompañar con ícono '✓' y texto.", bullet_style))
    elements.append(Paragraph("• Error / Ocupado: #D93636 (Rojo) — Obligatorio acompañar con ícono '✕' y texto.", bullet_style))
    
    # Grid
    elements.append(Paragraph("Espaciado y Layout", subheading_style))
    elements.append(Paragraph("• Sistema de Grid: Base 8px (8, 16, 24, 32).", bullet_style))
    elements.append(Paragraph("• Márgenes laterales: 16px en pantallas móviles.", bullet_style))
    
    # Components
    elements.append(Paragraph("Catálogo de Componentes Reutilizables", subheading_style))
    elements.append(Paragraph("• <b>Botones:</b> Primario (fondo azul, texto blanco), Secundario (outline azul), Deshabilitado (fondo gris).", bullet_style))
    elements.append(Paragraph("• <b>Campos de texto:</b> Estado Normal, Foco (borde primario) y Error (borde rojo y mensaje).", bullet_style))
    elements.append(Paragraph("• <b>Tarjetas de Horario (Slots):</b> Disponible, Ocupado (con baja opacidad y sin interactividad) y Seleccionado.", bullet_style))
    elements.append(Paragraph("• <b>Tarjeta de Tutoría:</b> Contenedor resumen con íconos para Docente, Fecha, Hora y Modalidad.", bullet_style))
    elements.append(Paragraph("• <b>Mensaje de Estado:</b> Banners contextuales para estados de Éxito, Cargando y Error.", bullet_style))

    # Consistency
    elements.append(Paragraph("Consistencia", subheading_style))
    elements.append(Paragraph("Todas las pantallas mantienen la misma ubicación de las acciones principales al pie de pantalla, la misma nomenclatura de etiquetas y respuestas consistentes del sistema.", body_style))
    
    elements.append(Spacer(1, 20))
    
    # Section 3
    elements.append(Paragraph("3. Especificaciones: Pantalla '04-Confirmada'", heading_style))
    elements.append(Paragraph("La cuarta pantalla del flujo resuelve problemas críticos identificados en las evidencias:", body_style))
    elements.append(Paragraph("• <b>Estado Inequívoco (E5):</b> Se incorpora un mensaje de éxito prominente (ícono check verde + '¡Tutoría confirmada!') para evitar que la reserva se pierda entre ambigüedades.", bullet_style))
    elements.append(Paragraph("• <b>Datos de la cita visibles (E4, E5):</b> Una tarjeta central presenta la información clave validada.", bullet_style))
    elements.append(Paragraph("• <b>Recuperación y Reprogramación (E10, E7):</b> Se integra un botón secundario claro de 'Reprogramar' que permite retornar al Paso 2 sin fricciones, asegurando que el sistema se mantenga actualizado si cambian los planes del estudiante.", bullet_style))

    doc.build(elements)

create_pdf('docs/04_decisiones_diseno.pdf')
