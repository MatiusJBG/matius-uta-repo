import time
from pathlib import Path

from playwright.sync_api import sync_playwright

URL = (Path(__file__).resolve().parent / "index.html").as_uri()

with sync_playwright() as p:
    browser = p.chromium.launch(headless=False)
    page = browser.new_page()
    page.on("dialog", lambda d: d.accept("Cliente desistió") if d.type == "prompt" else d.accept())
    page.goto(URL)
    print(page.title())
    time.sleep(3)

    # 1. Buscador, categoría y estado
    page.locator("#search").fill("lav")
    time.sleep(3)
    print("Buscador 'lav':", page.locator("#count").inner_text())
    page.locator("#search").fill("")
    page.locator("#filterCategory").select_option("Flores")
    time.sleep(3)
    print("Categoría Flores:", page.locator("#count").inner_text())
    page.locator("#filterStatus").select_option("Oculto")
    time.sleep(3)
    print("Ocultas:", page.locator("#productTable .product-name").inner_text())
    page.locator("#filterCategory").select_option("")
    page.locator("#filterStatus").select_option("")
    time.sleep(3)

    # 2. Crear un producto
    page.get_by_role("button", name="Nuevo producto").click()
    page.locator("#name").fill("Helecho Boston")
    page.locator("#price").fill("19.90")
    page.locator("#stock").fill("7")
    page.locator("#icon").select_option("Follaje")
    page.locator("#catInterior").check()
    page.locator("#catFlores").check()
    page.locator("#description").fill("Luz indirecta y riego frecuente.")
    time.sleep(3)
    page.get_by_role("button", name="Guardar").click()
    time.sleep(3)
    print("Productos:", page.locator("#count").inner_text())

    # 3. Editar ese mismo producto
    page.locator("#productTable tr").filter(has_text="Helecho Boston").get_by_role(
        "button", name="Editar").click()
    page.locator("#name").fill("Helecho de Boston")
    page.locator("#price").fill("22.50")
    page.locator("#stock").fill("9")
    time.sleep(3)
    page.get_by_role("button", name="Guardar").click()
    time.sleep(3)
    
    # 4. Ocultar, mostrar y eliminar el producto
    fila = page.locator("#productTable tr").filter(has_text="Helecho de Boston")
    fila.get_by_role("button", name="Ocultar").click()
    time.sleep(3)
    fila.get_by_role("button", name="Mostrar").click()
    time.sleep(3)
    fila.get_by_role("button", name="Eliminar").click()
    time.sleep(3)

    # 5. Pedido: cliente, producto, cantidad y entrega
    page.get_by_role("button", name="Pedidos").click()
    time.sleep(3)
    page.locator("#customer").fill("Matius JBG")
    page.locator("#orderProduct").select_option("4")
    page.locator("#quantity").fill("2")
    page.locator("#btnAddItem").click()
    time.sleep(3)
    page.locator("#deliveryHome").check()
    time.sleep(3)
    print("Total con envío:", page.locator("#orderTotal").inner_text())
    page.locator("#btnConfirmOrder").click()
    time.sleep(4)

    # 6. Historial: detalle y entrega del pedido
    page.locator("#ordersTable .btn-detail").click()
    time.sleep(3)
    page.locator("#btnCloseOrder").click()
    time.sleep(3)
    page.locator("#ordersTable .btn-deliver").click()
    time.sleep(3)
    print("Pedido:", page.locator("#ordersTable .badge").inner_text())

    # 7. Anular otro pedido con su motivo y restablecer los datos
    page.locator("#customer").fill("María Ruiz")
    page.locator("#orderProduct").select_option("8")
    page.locator("#btnAddItem").click()
    time.sleep(3)
    page.locator("#btnConfirmOrder").click()
    time.sleep(4)
    page.locator("#ordersTable .btn-cancel").last.click()
    time.sleep(3)
    print("Pedido:", page.locator("#ordersTable .badge").last.inner_text())
    page.get_by_role("button", name="Catálogo").click()
    page.get_by_role("button", name="Restablecer datos").click()
    time.sleep(3)
    print("Stock restablecido:", page.locator("#productTable tr").filter(
        has_text="Monstera").locator(".product-stock").inner_text())
    time.sleep(3)
    browser.close()
