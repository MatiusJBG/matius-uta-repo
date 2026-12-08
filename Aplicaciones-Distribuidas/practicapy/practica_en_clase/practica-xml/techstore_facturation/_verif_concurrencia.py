"""Verificación temporal (se elimina al terminar).

Comprueba la nueva política de concurrencia:
- Si hay stock para ambos, dos compras simultáneas se aceptan.
- Solo falla la que ya no alcanza stock (409 STOCK_INSUFICIENTE).
"""

import json
import os
import threading

import app as modulo
from app import app

CARPETA = modulo.CARPETA_FACTURAS


def stock():
    c = modulo.obtener_conexion()
    try:
        cur = c.cursor()
        cur.execute("SELECT Id, Stock FROM dbo.Productos ORDER BY Id")
        return {r.Id: int(r.Stock) for r in cur.fetchall()}
    finally:
        c.close()


def fijar_stock(pid, valor):
    c = modulo.obtener_conexion()
    try:
        cur = c.cursor()
        cur.execute("UPDATE dbo.Productos SET Stock = ? WHERE Id = ?", valor, pid)
        c.commit()
    finally:
        c.close()


def factura(numero, articulos):
    return {
        "numero": numero,
        "fecha": "2026-05-21",
        "cliente": {
            "nombre": "Ana López",
            "cedula_ruc": "1804567890",
            "correo": "ana@email.com",
            "direccion": "Ambato, Ecuador",
        },
        "productos": articulos,
    }


def comprar_simultaneo(cuerpos):
    """Lanza varias compras en paralelo y devuelve sus respuestas."""
    respuestas = []
    cerrojo = threading.Lock()

    def comprar(cuerpo):
        with app.test_client() as cli:
            r = cli.post("/api/factura", json=cuerpo)
            with cerrojo:
                respuestas.append(r)

    hilos = [threading.Thread(target=comprar, args=(c,)) for c in cuerpos]
    for h in hilos:
        h.start()
    for h in hilos:
        h.join()
    return respuestas


def main():
    inicial = stock()
    ids = list(inicial)
    casos = []

    def caso(nombre, ok, detalle=None):
        casos.append({"caso": nombre, "ok": bool(ok), "detalle": detalle})

    cli = app.test_client()
    r = cli.get("/api/productos")
    catalogo = r.get_json()
    caso(
        "GET /api/productos (imagen y version)",
        r.status_code == 200 and all(p["imagen_url"] and p["version"] for p in catalogo),
        len(catalogo),
    )

    # Se fijan stocks conocidos para poder probar escenarios deterministas.
    pid_a, pid_b, pid_c, pid_mouse = ids[2], ids[3], ids[1], ids[0]
    fijar_stock(pid_a, 5)
    fijar_stock(pid_b, 1)
    fijar_stock(pid_c, 3)

    # ---- A) Hay stock para los dos: ambas compras simultáneas se aceptan
    antes = stock()[pid_a]
    version_vieja = next(p["version"] for p in catalogo if p["id"] == pid_a)
    cuerpos = [
        factura(f"F001-CONC-A{i}", [
            {"id": pid_a, "cantidad": 1, "precio_unitario": 550.0, "version": version_vieja}
        ])
        for i in (1, 2)
    ]
    respuestas = comprar_simultaneo(cuerpos)
    codigos = sorted(r.status_code for r in respuestas)
    caso(
        "2 compras simultáneas con stock suficiente -> ambas 200",
        codigos == [200, 200] and stock()[pid_a] == antes - 2,
        {"codigos": codigos, "antes": antes, "despues": stock()[pid_a]},
    )
    caso(
        "ambas devuelven XML de factura",
        all(r.content_type.startswith("application/xml") for r in respuestas)
        and all(b"<Factura>" in r.data for r in respuestas),
    )

    # ---- B) Solo queda 1 unidad: una pasa y la otra falla por stock
    catalogo_b = cli.get("/api/productos").get_json()
    version_b = next(p["version"] for p in catalogo_b if p["id"] == pid_b)
    cuerpos_b = [
        factura(f"F001-CONC-B{i}", [
            {"id": pid_b, "cantidad": 1, "precio_unitario": 150.0, "version": version_b}
        ])
        for i in (1, 2)
    ]
    respuestas_b = comprar_simultaneo(cuerpos_b)
    codigos_b = sorted(r.status_code for r in respuestas_b)
    rechazada = next((r for r in respuestas_b if r.status_code == 409), None)
    codigo_error = (
        rechazada.get_json()["errores"][0]["codigo"] if rechazada is not None else None
    )
    caso(
        "sin stock suficiente -> una 200 y una 409 STOCK_INSUFICIENTE",
        codigos_b == [200, 409] and codigo_error == "STOCK_INSUFICIENTE"
        and stock()[pid_b] == 0,
        {"codigos": codigos_b, "codigo": codigo_error, "stock": stock()[pid_b]},
    )

    # ---- C) La Version vieja del cliente no bloquea la compra
    antes_c = stock()[pid_c]
    r = cli.post("/api/factura", json=factura("F001-CONC-C1", [
        {"id": pid_c, "cantidad": 2, "precio_unitario": 750.0, "version": "0000000000000001"}
    ]))
    caso(
        "version desactualizada ya NO bloquea: 200 y stock -2",
        r.status_code == 200 and stock()[pid_c] == antes_c - 2,
        {"status": r.status_code, "stock": stock()[pid_c]},
    )

    # ---- D) Stock insuficiente en un producto de un carrito con varios
    stock_mouse = stock()[pid_mouse]
    r = cli.post("/api/factura", json=factura("F001-CONC-D1", [
        {"id": pid_mouse, "cantidad": 1, "precio_unitario": 250.0},
        {"id": pid_b, "cantidad": 1, "precio_unitario": 150.0},  # quedó en 0
    ]))
    caso(
        "carrito mixto con un producto agotado -> 409 y no descuenta nada",
        r.status_code == 409
        and r.get_json()["errores"][0]["codigo"] == "STOCK_INSUFICIENTE"
        and stock()[pid_mouse] == stock_mouse,
        {"status": r.status_code, "stock": stock()[pid_mouse]},
    )

    # ---- E) Validaciones y rutas auxiliares
    r = cli.get("/")
    caso("GET /", r.status_code == 200)

    r = cli.get("/static/imagenes/mouse.jpg")
    caso("imagen estática", r.status_code == 200
         and r.content_type.startswith("image/"))

    r = cli.post("/api/factura", data="x", content_type="text/plain")
    caso("body no JSON -> 400", r.status_code == 400)

    r = cli.post("/api/factura", json=factura("F001-CONC-E0", []))
    caso("sin productos -> 400", r.status_code == 400)

    cuerpo = factura("F001-CONC-E1", [{"id": pid_mouse, "cantidad": 1}])
    cuerpo["cliente"] = {}
    r = cli.post("/api/factura", json=cuerpo)
    caso("cliente incompleto -> 400", r.status_code == 400
         and len(r.get_json()["errores"]) == 4)

    r = cli.post("/api/factura", json=factura("F001-CONC-E2", ["Laptop"]))
    caso("producto no objeto -> 400", r.status_code == 400)

    for etiqueta, cambios in (
        ("cantidad 0", {"cantidad": 0}),
        ("cantidad no entera", {"cantidad": 1.5}),
        ("cantidad no numérica", {"cantidad": "dos"}),
        ("precio 0", {"precio_unitario": 0}),
        ("precio no numérico", {"precio_unitario": "caro"}),
        ("id no numérico", {"id": "uno"}),
        ("sin id ni nombre", {"id": None, "nombre": ""}),
    ):
        articulo = {"id": pid_mouse, "cantidad": 1, "precio_unitario": 250.0}
        articulo.update(cambios)
        r = cli.post("/api/factura", json=factura(f"F001-CONC-{etiqueta}", [articulo]))
        caso(f"{etiqueta} -> 400", r.status_code == 400)

    # precio desactualizado
    r = cli.post("/api/factura", json=factura("F001-CONC-E3", [
        {"id": pid_mouse, "cantidad": 1, "precio_unitario": 999999.0}
    ]))
    caso("precio desactualizado -> 409",
         r.status_code == 409
         and r.get_json()["errores"][0]["codigo"] == "PRECIO_DESACTUALIZADO")

    # producto inexistente
    r = cli.post("/api/factura", json=factura("F001-CONC-E4", [
        {"id": 999999, "nombre": "Fantasma", "cantidad": 1, "precio_unitario": 1.0}
    ]))
    caso("producto inexistente -> 409",
         r.status_code == 409
         and r.get_json()["errores"][0]["codigo"] == "PRODUCTO_NO_ENCONTRADO")

    # reintento interno y agotamiento
    original = modulo._descontar_stock
    cuenta = {"n": 0}

    def falla_una_vez(cursor, item):
        cuenta["n"] += 1
        if cuenta["n"] == 1:
            raise modulo.Reintentable()
        return original(cursor, item)

    modulo._descontar_stock = falla_una_vez
    try:
        r = cli.post("/api/factura", json=factura("F001-CONC-R1", [
            {"id": pid_mouse, "cantidad": 1, "precio_unitario": 250.0}
        ]))
    finally:
        modulo._descontar_stock = original
    caso("reintento interno -> 200", r.status_code == 200 and cuenta["n"] == 2)

    def siempre_falla(cursor, item):
        raise modulo.Reintentable()

    modulo._descontar_stock = siempre_falla
    try:
        r = cli.post("/api/factura", json=factura("F001-CONC-R2", [
            {"id": pid_mouse, "cantidad": 1, "precio_unitario": 250.0}
        ]))
    finally:
        modulo._descontar_stock = original
    caso("reintentos agotados -> 409",
         r.status_code == 409
         and r.get_json()["errores"][0]["codigo"] == "CONFLICTO_CONCURRENCIA")

    r = cli.get("/api/facturas")
    caso("GET /api/facturas lista archivos",
         r.status_code == 200
         and any(a["archivo"].endswith("F001-CONC-R1.xml") for a in r.get_json()))

    # ---- limpieza
    for pid_l, valor in inicial.items():
        fijar_stock(pid_l, valor)
    for nombre in os.listdir(CARPETA):
        if nombre.startswith("F001-CONC"):
            os.remove(os.path.join(CARPETA, nombre))
    caso(
        "stock restaurado y sin facturas de prueba",
        stock() == inicial
        and not any(n.startswith("F001-CONC") for n in os.listdir(CARPETA)),
        stock(),
    )

    fallidos = [c for c in casos if not c["ok"]]
    print(json.dumps({
        "total": len(casos),
        "aprobados": len(casos) - len(fallidos),
        "fallidos": [c["caso"] for c in fallidos],
    }, ensure_ascii=False))
    for c in fallidos:
        print("FALLO:", c)
    return 0 if not fallidos else 1


if __name__ == "__main__":
    raise SystemExit(main())
