# -*- coding: utf-8 -*-
"""Pruebas con Selenium del catálogo «Vivero Hoja Verde» (index.html)."""
from selenium import webdriver
from selenium.webdriver.support.ui import Select
import time

driver = webdriver.Chrome()
driver.get("file:///C:/Users/Matius/Desktop/Universidad/GESTION/Pruebas%20Selenium%20y%20playwirght/index.html"); time.sleep(3)
print(driver.title)
# 1. Filtros: buscador, categoría y estado
driver.find_element("id", "search").send_keys("lav"); time.sleep(3)
print("Buscador:", driver.find_element("id", "count").text)
driver.find_element("id", "search").clear()
Select(driver.find_element("id", "filterCategory")).select_by_visible_text("Flores"); time.sleep(3)
print("Categoría Flores:", driver.find_element("id", "count").text)
Select(driver.find_element("id", "filterStatus")).select_by_visible_text("Ocultos"); time.sleep(3)
print("Ocultas:", driver.find_element("css selector", "#productTable .product-name").text)
Select(driver.find_element("id", "filterCategory")).select_by_index(0); Select(driver.find_element("id", "filterStatus")).select_by_index(0)
# 2. Crear un producto (todos los campos)
driver.find_element("id", "btnNew").click()
driver.find_element("id", "name").send_keys("Helecho Boston"); driver.find_element("id", "price").send_keys("19.90")
driver.find_element("id", "stock").send_keys("7"); Select(driver.find_element("id", "icon")).select_by_value("🌿")
driver.find_element("id", "catInterior").click(); driver.find_element("id", "catFlores").click()
driver.find_element("id", "description").send_keys("Luz indirecta y riego frecuente."); time.sleep(3)
driver.find_element("id", "btnSave").click(); time.sleep(3); driver.switch_to.alert.accept(); time.sleep(3)
print("Productos:", driver.find_element("id", "count").text)
# 3. Editar ese mismo producto
driver.find_element("css selector", "#productTable tr:last-child .btn-edit").click()
driver.find_element("id", "name").clear(); driver.find_element("id", "name").send_keys("Helecho de Boston")
driver.find_element("id", "price").clear(); driver.find_element("id", "price").send_keys("22.50")
driver.find_element("id", "stock").clear(); driver.find_element("id", "stock").send_keys("9"); time.sleep(3)
driver.find_element("id", "btnSave").click(); time.sleep(3); driver.switch_to.alert.accept(); time.sleep(3)
# 4. Ocultar, mostrar y eliminar el producto
driver.find_element("css selector", "#productTable tr:last-child .btn-toggle").click(); time.sleep(3); driver.switch_to.alert.accept(); time.sleep(3)
driver.find_element("css selector", "#productTable tr:last-child .btn-toggle").click(); time.sleep(3); driver.switch_to.alert.accept(); time.sleep(3)
driver.find_element("css selector", "#productTable tr:last-child .btn-delete").click(); time.sleep(3); driver.switch_to.alert.accept(); time.sleep(3)
# 5. Pedido: cliente, producto, cantidad y entrega
driver.find_element("id", "tabOrders").click(); time.sleep(3)
driver.find_element("id", "customer").send_keys("Jonnhy Jumbo")
Select(driver.find_element("id", "orderProduct")).select_by_value("4")
driver.find_element("id", "quantity").clear(); driver.find_element("id", "quantity").send_keys("2")
driver.find_element("id", "btnAddItem").click(); time.sleep(3)
driver.find_element("id", "deliveryHome").click(); time.sleep(3)
print("Total con envío:", driver.find_element("id", "orderTotal").text)
driver.find_element("id", "btnConfirmOrder").click(); time.sleep(2); driver.switch_to.alert.accept(); time.sleep(2); driver.switch_to.alert.accept(); time.sleep(3)
# 6. Historial: detalle y entrega del pedido
driver.find_element("css selector", "#ordersTable .btn-detail").click(); time.sleep(3)
driver.find_element("id", "btnCloseOrder").click(); time.sleep(3)
driver.find_element("css selector", "#ordersTable .btn-deliver").click(); time.sleep(3); driver.switch_to.alert.accept(); time.sleep(3)
print("Pedido:", driver.find_element("css selector", "#ordersTable .badge").text)
# 7. Anular otro pedido y restablecer los datos
driver.find_element("id", "customer").send_keys("María Ruiz")
Select(driver.find_element("id", "orderProduct")).select_by_value("8")
driver.find_element("id", "btnAddItem").click(); time.sleep(3)
driver.find_element("id", "btnConfirmOrder").click(); time.sleep(2); driver.switch_to.alert.accept(); time.sleep(2); driver.switch_to.alert.accept(); time.sleep(3)
driver.find_element("css selector", "#ordersTable .btn-cancel:not([disabled])").click(); time.sleep(3)
driver.switch_to.alert.send_keys("Cliente desistió"); driver.switch_to.alert.accept(); time.sleep(3)
print("Pedido:", driver.find_elements("css selector", "#ordersTable .badge")[-1].text)
driver.find_element("id", "tabCatalog").click()
driver.find_element("id", "btnReset").click(); time.sleep(3); driver.switch_to.alert.accept(); time.sleep(3)
print("Stock restablecido:", driver.find_element("css selector", "#productTable tr:first-child .product-stock").text)
time.sleep(3)
driver.quit()
