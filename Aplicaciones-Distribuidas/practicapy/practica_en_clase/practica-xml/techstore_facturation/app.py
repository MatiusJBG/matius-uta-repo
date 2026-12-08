"""Servicio REST de facturación TechStore 360.

- Catálogo: se lee de SQL Server (LocalDB) `TareaSegura.dbo.Productos`.
- Stock: se descuenta de forma transaccional. La fila se lee con bloqueo de
  actualización (`UPDLOCK/ROWLOCK`) y el `UPDATE` valida la `Version`
  (rowversion) leída; varias compras simultáneas se serializan y **todas se
  aceptan mientras haya stock**. Solo falla cuando ya no alcanza el stock
  (`409 STOCK_INSUFICIENTE`).
- Factura: se guarda como archivo XML en `facturas/` y además se devuelve en el
  cuerpo de la respuesta (`application/xml`), que es lo que pinta el panel
  "Factura XML" del cliente. Los metadatos van en cabeceras `X-Factura-*`.
"""

import os
import re
import time
from xml.dom import minidom
import xml.etree.ElementTree as ET

import pyodbc
from flask import Flask, jsonify, request, Response

app = Flask(__name__)

# Constante de IVA (15%)
IVA_PORCENTAJE = 0.15

# --- Conexión a la base de datos -------------------------------------------
DB_DRIVER = os.getenv("TS_DB_DRIVER", "ODBC Driver 18 for SQL Server")
DB_SERVER = os.getenv("TS_DB_SERVER", r"(localdb)\MSSQLLocalDB")
DB_NAME = os.getenv("TS_DB_NAME", "TareaSegura")

CADENA_CONEXION = (
    f"DRIVER={{{DB_DRIVER}}};"
    f"SERVER={DB_SERVER};"
    f"DATABASE={DB_NAME};"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;"
)

# Carpeta donde se escriben las facturas XML (se abre desde el editor).
CARPETA_FACTURAS = os.path.join(
    os.path.dirname(os.path.abspath(__file__)), "facturas"
)

# Intentos ante conflictos internos (deadlock) antes de devolver 409.
MAX_INTENTOS = 5
# Tolerancia al comparar el precio enviado por el cliente con el de la BD.
TOLERANCIA_PRECIO = 0.01


def obtener_conexion():
    """Abre una conexión nueva a la base de datos (autocommit deshabilitado)."""
    return pyodbc.connect(CADENA_CONEXION, timeout=10)


class ConflictoConcurrencia(Exception):
    """El estado de la fila cambió respecto a lo que vio el cliente."""

    def __init__(self, mensaje, codigo="CONFLICTO_CONCURRENCIA"):
        super().__init__(mensaje)
        self.mensaje = mensaje
        self.codigo = codigo


class StockInsuficiente(Exception):
    def __init__(self, mensaje):
        super().__init__(mensaje)
        self.mensaje = mensaje


class Reintentable(Exception):
    """Falló el intento por deadlock; se puede volver a intentar."""


def _version_hex(valor):
    """Convierte el rowversion de SQL Server a texto hexadecimal."""
    if valor is None:
        return None
    if isinstance(valor, (bytes, bytearray)):
        return bytes(valor).hex()
    return str(valor)


@app.after_request
def permitir_cors(respuesta):
    """Habilita CORS para que el cliente Flutter Web pueda consumir la API."""
    respuesta.headers["Access-Control-Allow-Origin"] = "*"
    respuesta.headers["Access-Control-Allow-Headers"] = "Content-Type, Accept"
    respuesta.headers["Access-Control-Allow-Methods"] = "GET, POST, OPTIONS"
    return respuesta


@app.route("/")
def inicio():
    return "Servicio de Facturación TechStore 360 funcionando"


@app.route("/api/productos", methods=["GET"])
def obtener_productos():
    """Devuelve el catálogo real de productos almacenado en SQL Server."""
    conexion = obtener_conexion()
    try:
        cursor = conexion.cursor()
        cursor.execute(
            "SELECT Id, Nombre, Precio, Imagen, Stock, Version "
            "FROM dbo.Productos ORDER BY Id"
        )
        productos = [
            {
                "id": fila.Id,
                "nombre": fila.Nombre,
                "precio": float(fila.Precio),
                "stock": int(fila.Stock),
                "imagen_url": (fila.Imagen or "").strip(),
                "version": _version_hex(fila.Version),
            }
            for fila in cursor.fetchall()
        ]
    finally:
        conexion.close()

    return jsonify(productos), 200


def formatear_xml(elemento):
    """Formatea el árbol XML para incluir saltos de línea e indentación legible."""
    xml_sin_formato = ET.tostring(elemento, encoding="utf-8")
    xml_formateado = minidom.parseString(xml_sin_formato).toprettyxml(indent="  ")
    return xml_formateado


def validar_datos(datos):
    """Valida el JSON de entrada.

    Cada producto puede venir identificado por `id` o, si no se envía, por
    `nombre` (así sigue funcionando el contrato original de `tareaAD.md`).
    """
    errores = []

    if datos is None:
        errores.append({
            "campo": "body",
            "error": "No se recibió un JSON válido.",
            "codigo": "JSON_INVALIDO",
        })
        return errores

    if not datos.get("numero"):
        errores.append({
            "campo": "numero",
            "error": "El número de factura es obligatorio.",
            "codigo": "CAMPO_OBLIGATORIO",
        })

    if not datos.get("fecha"):
        errores.append({
            "campo": "fecha",
            "error": "La fecha es obligatoria.",
            "codigo": "CAMPO_OBLIGATORIO",
        })

    cliente = datos.get("cliente")
    if not isinstance(cliente, dict):
        errores.append({
            "campo": "cliente",
            "error": "Los datos del cliente son obligatorios.",
            "codigo": "CAMPO_OBLIGATORIO",
        })
    else:
        for campo, mensaje in (
            ("nombre", "El nombre del cliente es obligatorio."),
            ("cedula_ruc", "La cédula o RUC es obligatorio."),
            ("correo", "El correo es obligatorio."),
            ("direccion", "La dirección es obligatoria."),
        ):
            if not cliente.get(campo):
                errores.append({
                    "campo": f"cliente.{campo}",
                    "error": mensaje,
                    "codigo": "CAMPO_OBLIGATORIO",
                })

    productos = datos.get("productos")
    if not isinstance(productos, list) or len(productos) == 0:
        errores.append({
            "campo": "productos",
            "error": "Debe existir al menos un producto.",
            "codigo": "CAMPO_OBLIGATORIO",
        })
        return errores

    for i, producto in enumerate(productos, start=1):
        if not isinstance(producto, dict):
            errores.append({
                "campo": f"productos[{i}]",
                "error": "El producto debe ser un objeto JSON.",
                "codigo": "TIPO_INVALIDO",
            })
            continue

        identificador = producto.get("id")
        if identificador is not None:
            try:
                if int(identificador) <= 0:
                    raise ValueError
            except (TypeError, ValueError):
                errores.append({
                    "campo": f"productos[{i}].id",
                    "error": "El id del producto debe ser numérico.",
                    "codigo": "TIPO_INVALIDO",
                })
        elif not producto.get("nombre"):
            errores.append({
                "campo": f"productos[{i}].id",
                "error": "Indique el id o el nombre del producto.",
                "codigo": "CAMPO_OBLIGATORIO",
            })

        # Validación de cantidad
        try:
            cantidad = float(producto.get("cantidad", 0))
            if cantidad <= 0:
                errores.append({
                    "campo": f"productos[{i}].cantidad",
                    "error": "La cantidad debe ser mayor a 0.",
                    "codigo": "VALOR_INVALIDO",
                })
            elif not cantidad.is_integer():
                errores.append({
                    "campo": f"productos[{i}].cantidad",
                    "error": "La cantidad debe ser un número entero.",
                    "codigo": "VALOR_INVALIDO",
                })
        except (ValueError, TypeError):
            errores.append({
                "campo": f"productos[{i}].cantidad",
                "error": "La cantidad debe ser numérica.",
                "codigo": "TIPO_INVALIDO",
            })

        # Validación de precio unitario (opcional: si falta se usa el de la BD)
        precio = producto.get("precio_unitario")
        if precio is not None:
            try:
                if float(precio) <= 0:
                    errores.append({
                        "campo": f"productos[{i}].precio_unitario",
                        "error": "El precio unitario debe ser mayor a 0.",
                        "codigo": "VALOR_INVALIDO",
                    })
            except (ValueError, TypeError):
                errores.append({
                    "campo": f"productos[{i}].precio_unitario",
                    "error": "El precio unitario debe ser numérico.",
                    "codigo": "TIPO_INVALIDO",
                })

    return errores


def _nombre_archivo_factura(numero):
    """Genera un nombre de archivo único y seguro para la factura."""
    base = re.sub(r"[^A-Za-z0-9._-]", "_", str(numero)).strip("._") or "factura"
    candidato = f"{base}.xml"
    contador = 2
    while os.path.exists(os.path.join(CARPETA_FACTURAS, candidato)):
        candidato = f"{base}_{contador}.xml"
        contador += 1
    return candidato


def _descontar_stock(cursor, item):
    """Bloquea el producto, valida el stock y lo descuenta.

    `WITH (UPDLOCK, ROWLOCK)` toma el bloqueo de actualización en el orden de Id
    (los ítems llegan ordenados), evitando ciclos de deadlock. Si hay stock,
    la compra se acepta aunque otro equipo haya comprado el mismo producto
    (la `Version` del cliente no se usa como candado, solo la leída de la BD).
    """
    if item.get("id") is not None:
        cursor.execute(
            "SELECT Id, Nombre, Precio, Stock, Version "
            "FROM dbo.Productos WITH (UPDLOCK, ROWLOCK) WHERE Id = ?",
            int(item["id"]),
        )
        fila = cursor.fetchone()
    else:
        # Compatibilidad con el contrato original (solo nombre).
        cursor.execute(
            "SELECT Id, Nombre, Precio, Stock, Version "
            "FROM dbo.Productos WITH (UPDLOCK, ROWLOCK) WHERE Nombre = ?",
            str(item["nombre"]).strip(),
        )
        fila = cursor.fetchone()

    if fila is None:
        identificador = item.get("id", item.get("nombre"))
        raise ConflictoConcurrencia(
            f"El producto '{identificador}' no existe.",
            codigo="PRODUCTO_NO_ENCONTRADO",
        )

    # La `Version` del cliente es informativa: no bloquea la compra. Mientras la
    # fila tenga stock suficiente se permite vender, aunque otro equipo ya haya
    # comprado (la resta se hace sobre el stock leído con bloqueo).
    precio_bd = float(fila.Precio)
    if item.get("precio_unitario") is not None:
        precio_cliente = float(item["precio_unitario"])
        if abs(precio_bd - precio_cliente) > TOLERANCIA_PRECIO:
            raise ConflictoConcurrencia(
                f"El precio de '{fila.Nombre}' cambió (BD: {precio_bd:.2f}). "
                "Actualice el catálogo e intente nuevamente.",
                codigo="PRECIO_DESACTUALIZADO",
            )

    cantidad = int(float(item["cantidad"]))
    if int(fila.Stock) < cantidad:
        raise StockInsuficiente(
            f"Stock insuficiente para '{fila.Nombre}': "
            f"disponible {int(fila.Stock)}, solicitado {cantidad}."
        )

    # Descuento atómico: la condición de versión usa la versión recién leída
    # bajo bloqueo, de modo que dos compras simultáneas se serializan y ambas
    # descuentan mientras haya stock.
    cursor.execute(
        "UPDATE dbo.Productos SET Stock = Stock - ? "
        "WHERE Id = ? AND Version = ?",
        cantidad,
        fila.Id,
        fila.Version,
    )
    if cursor.rowcount != 1:
        # Otro proceso modificó la fila pese al bloqueo: se reintenta.
        raise Reintentable()

    return {
        "id": fila.Id,
        "nombre": fila.Nombre,
        "cantidad": cantidad,
        "precio_unitario": precio_bd,
        "subtotal": precio_bd * cantidad,
    }


def crear_factura_xml(datos, detalle):
    """Construye las etiquetas y estructura jerárquica XML de la factura."""
    factura = ET.Element("Factura")

    # Cabecera
    cabecera = ET.SubElement(factura, "Cabecera")
    ET.SubElement(cabecera, "Numero").text = datos["numero"]
    ET.SubElement(cabecera, "Fecha").text = datos["fecha"]

    # Datos del Cliente
    cliente = ET.SubElement(factura, "Cliente")
    ET.SubElement(cliente, "Nombre").text = datos["cliente"]["nombre"]
    ET.SubElement(cliente, "CedulaRUC").text = datos["cliente"]["cedula_ruc"]
    ET.SubElement(cliente, "Correo").text = datos["cliente"]["correo"]
    ET.SubElement(cliente, "Direccion").text = datos["cliente"]["direccion"]

    # Detalle de Productos (precios tomados de la base de datos)
    detalle_xml = ET.SubElement(factura, "Detalle")
    subtotal_general = 0.0

    for item in detalle:
        subtotal_producto = item["subtotal"]
        subtotal_general += subtotal_producto

        producto = ET.SubElement(detalle_xml, "Producto")
        ET.SubElement(producto, "Nombre").text = item["nombre"]
        ET.SubElement(producto, "Cantidad").text = str(item["cantidad"])
        ET.SubElement(producto, "PrecioUnitario").text = (
            f"{item['precio_unitario']:.2f}"
        )
        ET.SubElement(producto, "Subtotal").text = f"{subtotal_producto:.2f}"

    # Totales e impuestos
    iva = subtotal_general * IVA_PORCENTAJE
    total = subtotal_general + iva

    totales = ET.SubElement(factura, "Totales")
    ET.SubElement(totales, "Subtotal").text = f"{subtotal_general:.2f}"
    ET.SubElement(totales, "IVA").text = f"{iva:.2f}"
    ET.SubElement(totales, "Total").text = f"{total:.2f}"

    # Estado de la factura
    ET.SubElement(factura, "Estado").text = "Generada"

    return formatear_xml(factura), subtotal_general, iva, total


def registrar_venta(datos):
    """Aplica la venta y escribe la factura en disco dentro de la transacción.

    El archivo XML se escribe antes del `COMMIT`; si el commit falla se elimina
    el archivo y se revierte el stock, de modo que nunca queda una factura sin
    su descuento (ni un descuento sin su factura).
    """
    items = sorted(
        datos["productos"],
        key=lambda p: (0, int(p["id"])) if p.get("id") is not None else (1, 0),
    )
    os.makedirs(CARPETA_FACTURAS, exist_ok=True)

    for intento in range(1, MAX_INTENTOS + 1):
        conexion = None
        ruta_creada = None
        try:
            conexion = obtener_conexion()
            cursor = conexion.cursor()
            detalle = [_descontar_stock(cursor, item) for item in items]
            xml_texto, subtotal, iva, total = crear_factura_xml(datos, detalle)

            nombre_archivo = _nombre_archivo_factura(datos["numero"])
            ruta_creada = os.path.join(CARPETA_FACTURAS, nombre_archivo)
            with open(ruta_creada, "w", encoding="utf-8") as archivo:
                archivo.write(xml_texto)

            conexion.commit()
            return {
                "xml": xml_texto,
                "archivo": f"facturas/{nombre_archivo}",
                "ruta": ruta_creada,
                "detalle": detalle,
                "subtotal": subtotal,
                "iva": iva,
                "total": total,
            }
        except pyodbc.Error as error:
            if conexion is not None:
                conexion.rollback()
            _eliminar_si_existe(ruta_creada)
            # 1205 = deadlock; 40001 = conflicto de serialización.
            if any(str(codigo) in str(error) for codigo in ("1205", "40001")):
                if intento == MAX_INTENTOS:
                    raise ConflictoConcurrencia(
                        "No se pudo completar la venta por congestión. "
                        "Intente nuevamente.",
                        codigo="CONFLICTO_CONCURRENCIA",
                    ) from error
                time.sleep(0.05 * intento)
                continue
            raise
        except Reintentable:
            if conexion is not None:
                conexion.rollback()
            _eliminar_si_existe(ruta_creada)
            if intento == MAX_INTENTOS:
                raise ConflictoConcurrencia(
                    "No se pudo completar la venta por congestión. "
                    "Intente nuevamente.",
                    codigo="CONFLICTO_CONCURRENCIA",
                )
            time.sleep(0.05 * intento)
        except Exception:
            if conexion is not None:
                conexion.rollback()
            _eliminar_si_existe(ruta_creada)
            raise
        finally:
            if conexion is not None:
                conexion.close()

    raise ConflictoConcurrencia(
        "No se pudo completar la venta por congestión. Intente nuevamente.",
        codigo="CONFLICTO_CONCURRENCIA",
    )


def _eliminar_si_existe(ruta):
    if ruta and os.path.exists(ruta):
        try:
            os.remove(ruta)
        except OSError:
            pass


@app.route("/api/factura", methods=["POST"])
def generar_factura():
    datos = request.get_json(silent=True)
    errores = validar_datos(datos)

    if errores:
        return (
            jsonify({
                "estado": "error",
                "mensaje": "Datos inválidos. No se pudo generar la factura.",
                "errores": errores,
            }),
            400,
        )

    try:
        resultado = registrar_venta(datos)
    except StockInsuficiente as error:
        return (
            jsonify({
                "estado": "conflicto",
                "mensaje": error.mensaje,
                "errores": [{
                    "campo": "productos",
                    "error": error.mensaje,
                    "codigo": "STOCK_INSUFICIENTE",
                }],
            }),
            409,
        )
    except ConflictoConcurrencia as error:
        return (
            jsonify({
                "estado": "conflicto",
                "mensaje": error.mensaje,
                "errores": [{
                    "campo": "productos",
                    "error": error.mensaje,
                    "codigo": error.codigo,
                }],
            }),
            409,
        )

    # La factura se guarda como archivo XML en disco y además se devuelve en el
    # cuerpo (application/xml), que es lo que muestra el panel "Factura XML".
    return Response(
        resultado["xml"],
        mimetype="application/xml",
        status=200,
        headers={
            "X-Factura-Archivo": resultado["archivo"],
            "X-Factura-Numero": str(datos["numero"]),
            "X-Factura-Total": f"{resultado['total']:.2f}",
            "X-Compra-Mensaje": "Compra realizada",
            "Access-Control-Expose-Headers": (
                "X-Factura-Archivo, X-Factura-Numero, "
                "X-Factura-Total, X-Compra-Mensaje"
            ),
        },
    )


@app.route("/api/facturas", methods=["GET"])
def listar_facturas():
    """Lista las facturas XML generadas en disco (más recientes primero)."""
    if not os.path.isdir(CARPETA_FACTURAS):
        return jsonify([]), 200

    archivos = [
        {
            "archivo": f"facturas/{nombre}",
            "tamano": os.path.getsize(os.path.join(CARPETA_FACTURAS, nombre)),
            "modificado": time.strftime(
                "%Y-%m-%d %H:%M:%S",
                time.localtime(os.path.getmtime(os.path.join(CARPETA_FACTURAS, nombre))),
            ),
        }
        for nombre in os.listdir(CARPETA_FACTURAS)
        if nombre.lower().endswith(".xml")
    ]
    archivos.sort(key=lambda a: a["modificado"], reverse=True)
    return jsonify(archivos), 200


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
