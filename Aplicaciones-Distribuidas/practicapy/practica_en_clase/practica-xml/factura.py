from xml.dom import minidom
import xml.etree.ElementTree as ET

#Seccionde la cabecera
factura=ET.Element("factura")
cabecera=ET.SubElement(factura,"cabecera")
ET.SubElement(cabecera,"numero").text="F001-00004"
ET.SubElement(cabecera,"fecha").text="2026-11-04"

#Parte de cliente
cliente=ET.SubElement(factura,"cliente")
ET.SubElement(cliente,"nombre").text="Carlos Medina"
ET.SubElement(cliente,"CedulaRuc").text="1801234567"

#Seccion del detalle
detalle= ET.SubElement(factura,"Detalle")
productos = [
    ("Teclado Mecanico RedDragon", 1, 65.00),
    ("Mouse Gamer", 2, 25.50),
    ("Audifonos", 1, 40.00),
]
subtotal = 0
for nombre, cantidad, precio in productos:
    producto = ET.SubElement(detalle,"producto")
    ET.SubElement(producto,"Nombre").text = nombre
    ET.SubElement(producto,"Cantidad").text = str(cantidad)
    ET.SubElement(producto,"PrecioUnitario").text = f"{precio:.2f}"
    subtotal += cantidad * precio

totales= ET.SubElement(factura,"Totales")
iva = round(subtotal * 0.15, 2)
total = subtotal + iva
ET.SubElement(totales,"Subtotal").text = f"{subtotal:.2f}"
ET.SubElement(totales,"IVA").text = f"{iva:.2f}"
ET.SubElement(totales,"Total").text = f"{total:.2f}"

ET.SubElement(factura,"Estado").text="Generada"

xml_sin_formato=ET.tostring(factura,encoding="utf-8",method="xml")
xml_formateado= minidom.parseString(xml_sin_formato).toprettyxml(indent="  ")
arbol=ET.ElementTree(ET.fromstring(xml_formateado))
arbol.write("factura2.xml", encoding="utf-8", xml_declaration=True)