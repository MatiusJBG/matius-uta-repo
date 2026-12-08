# ==========================================================
# PRUEBAS DE SISTEMA CON SELENIUM - GESTION BANCARIA
# Pagina probada : index1.html
# Acciones       : agregar/editar/eliminar cliente,
#                  agregar/desactivar cuentas,
#                  realizar depositos y eliminar depositos
# ==========================================================

from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.support.select import Select
from datetime import date
import time

# ---------- ABRIR EL SISTEMA EN EL NAVEGADOR ----------
driver = webdriver.Chrome()
driver.maximize_window()
driver.get("file:///C:/Users/Matius/Desktop/Universidad/GESTION/RECUPERACION-SELENIUM/index1.html")
time.sleep(3)  # CAPTURA 1: sistema abierto en la vista Clientes

# ---------- COMPONENTES DEL MENU LATERAL ----------
btn_menu_clientes = driver.find_element(By.XPATH, "//button[text()='Clientes']")
btn_menu_cuentas = driver.find_element(By.XPATH, "//button[text()='Cuentas']")
btn_menu_depositos = driver.find_element(By.XPATH, "//button[text()='Depósitos']")
btn_menu_eliminados = driver.find_element(By.XPATH, "//button[text()='Depósitos Eliminados']")

# ---------- COMPONENTES DEL FORMULARIO DE CLIENTES ----------
txt_cedula = driver.find_element(By.ID, "clienteCedula")
txt_nombre = driver.find_element(By.ID, "clienteNombre")
txt_apellido = driver.find_element(By.ID, "clienteApellido")
txt_correo = driver.find_element(By.ID, "clienteCorreo")
txt_telefono = driver.find_element(By.ID, "clienteTelefono")
btn_guardar_cliente = driver.find_element(By.XPATH, "//button[text()='Agregar Cliente']")

# ==========================================================
# 1) CLIENTES: AGREGAR
# ==========================================================
btn_menu_clientes.click()

# Cliente 1 (se queda en el sistema)
txt_cedula.send_keys("1500973183")
txt_nombre.send_keys("Matias")
txt_apellido.send_keys("Morales")
txt_correo.send_keys("matias.morales@gmail.com")
txt_telefono.send_keys("0998765432")
btn_guardar_cliente.click()
time.sleep(3)  # CAPTURA 2: primer cliente agregado a la lista

# Cliente 2 (se va a editar)
txt_cedula.send_keys("1500973185")
txt_nombre.send_keys("Jose")
txt_apellido.send_keys("Mera")
txt_correo.send_keys("jose.mera@gmail.com")
txt_telefono.send_keys("0987654321")
btn_guardar_cliente.click()
time.sleep(2)

# Cliente 3 (se va a eliminar)
txt_cedula.send_keys("1500973190")
txt_nombre.send_keys("Pedro")
txt_apellido.send_keys("Pico")
txt_correo.send_keys("pedro.pico@gmail.com")
txt_telefono.send_keys("0976543210")
btn_guardar_cliente.click()

# Comprobar que se guardaron los tres clientes
lista_clientes = driver.find_elements(By.CSS_SELECTOR, "#listaClientes .card")
assert len(lista_clientes) == 3, "No se guardaron los tres clientes"
time.sleep(3)  # CAPTURA 3: los tres clientes agregados

# ==========================================================
# 2) CLIENTES: EDITAR
# ==========================================================
# Se edita el segundo cliente (Jose Mera)
btn_editar_cliente = driver.find_elements(By.XPATH, "//div[@id='listaClientes']//button[text()='Editar']")
btn_editar_cliente[1].click()

# El formulario se carga con los datos del cliente seleccionado
cedula_editada = txt_cedula.get_attribute("value")
assert cedula_editada == "1500973185", "No se cargaron los datos del cliente a editar"

# Se cambia el nombre y se guarda
txt_nombre.clear()
txt_nombre.send_keys("Jhon")
btn_guardar_cliente.click()
time.sleep(3)  # CAPTURA 4: cliente editado (Jhon Mera)

# Comprobar el cambio en la lista
lista_clientes = driver.find_elements(By.CSS_SELECTOR, "#listaClientes .card")
assert "Jhon Mera" in lista_clientes[1].text, "El cliente no se edito"

# ==========================================================
# 3) CLIENTES: ELIMINAR
# ==========================================================
# Se elimina el tercer cliente (Pedro Pico)
btn_eliminar_cliente = driver.find_elements(By.XPATH, "//div[@id='listaClientes']//button[text()='Eliminar']")
btn_eliminar_cliente[2].click()

# Comprobar que quedan dos clientes
lista_clientes = driver.find_elements(By.CSS_SELECTOR, "#listaClientes .card")
assert len(lista_clientes) == 2, "El cliente no se elimino"
assert "Pedro" not in lista_clientes[1].text, "Se elimino el cliente equivocado"
time.sleep(3)  # CAPTURA 5: cliente eliminado (quedan dos)

# ==========================================================
# 4) CUENTAS: AGREGAR
# ==========================================================
btn_menu_cuentas.click()

# ---------- COMPONENTES DEL FORMULARIO DE CUENTAS ----------
sel_cuenta_cliente = driver.find_element(By.ID, "cuentaCliente")
sel_cuenta_tipo = driver.find_element(By.ID, "cuentaTipo")
btn_guardar_cuenta = driver.find_element(By.XPATH, "//button[text()='Agregar Cuenta']")
combo_cliente = Select(sel_cuenta_cliente)
combo_tipo = Select(sel_cuenta_tipo)

# Cuenta 1: Ahorro de Matias Morales
combo_cliente.select_by_visible_text("Matias Morales")
combo_tipo.select_by_visible_text("Ahorro")
btn_guardar_cuenta.click()

# Cuenta 2: Corriente de Jhon Mera
combo_cliente.select_by_visible_text("Jhon Mera")
combo_tipo.select_by_visible_text("Corriente")
btn_guardar_cuenta.click()

# Cuenta 3: Ahorro de Jhon Mera (esta cuenta se va a desactivar)
combo_cliente.select_by_visible_text("Jhon Mera")
combo_tipo.select_by_visible_text("Ahorro")
btn_guardar_cuenta.click()

# Comprobar que se guardaron las tres cuentas
lista_cuentas = driver.find_elements(By.CSS_SELECTOR, "#listaCuentas .card")
assert len(lista_cuentas) == 3, "No se guardaron las tres cuentas"
time.sleep(3)  # CAPTURA 6: tres cuentas agregadas

# ==========================================================
# 5) CUENTAS: DESACTIVAR
# ==========================================================
# Se desactiva la tercera cuenta (Ahorro de Jhon Mera)
btn_desactivar_cuenta = driver.find_elements(By.XPATH, "//div[@id='listaCuentas']//button[text()='Desactivar']")
btn_desactivar_cuenta[2].click()

# Comprobar el estado de la cuenta desactivada
lista_cuentas = driver.find_elements(By.CSS_SELECTOR, "#listaCuentas .card")
assert "Desactivada" in lista_cuentas[2].text, "La cuenta no se desactivo"
time.sleep(3)  # CAPTURA 7: cuenta desactivada (tarjeta gris)

# ==========================================================
# 6) DEPOSITOS: AGREGAR EN LAS DIFERENTES CUENTAS
# ==========================================================
btn_menu_depositos.click()

# ---------- COMPONENTES DEL FORMULARIO DE DEPOSITOS ----------
sel_deposito_cuenta = driver.find_element(By.ID, "depositoCuenta")
txt_deposito_fecha = driver.find_element(By.ID, "depositoFecha")
txt_deposito_monto = driver.find_element(By.ID, "depositoMonto")
btn_guardar_deposito = driver.find_element(By.XPATH, "//button[text()='Agregar Depósito']")
combo_deposito = Select(sel_deposito_cuenta)

# La cuenta desactivada ya no aparece en la lista de cuentas para depositar
cuentas_disponibles = [opcion.text for opcion in combo_deposito.options]
assert cuentas_disponibles == ["Matias Morales - Ahorro", "Jhon Mera - Corriente"], cuentas_disponibles

# Deposito 1: en la cuenta de ahorro de Matias Morales
fecha_deposito = date.today()
combo_deposito.select_by_visible_text("Matias Morales - Ahorro")
txt_deposito_fecha.send_keys(fecha_deposito.strftime("%d/%m/%Y"))
txt_deposito_monto.send_keys("500")
btn_guardar_deposito.click()
time.sleep(3)  # CAPTURA 8: primer deposito realizado

# Deposito 2: en la cuenta corriente de Jhon Mera
combo_deposito.select_by_visible_text("Jhon Mera - Corriente")
txt_deposito_fecha.clear()
txt_deposito_fecha.send_keys(fecha_deposito.strftime("%d/%m/%Y"))
txt_deposito_monto.clear()
txt_deposito_monto.send_keys("1250")
btn_guardar_deposito.click()

# Comprobar los dos depositos en cuentas diferentes
lista_depositos = driver.find_elements(By.CSS_SELECTOR, "#listaDepositos .card")
assert len(lista_depositos) == 2, "No se guardaron los dos depositos"
assert "Matias Morales" in lista_depositos[0].text
assert "Jhon Mera" in lista_depositos[1].text
time.sleep(3)  # CAPTURA 9: dos depositos en cuentas diferentes

# ==========================================================
# 7) DEPOSITOS: ELIMINAR
# ==========================================================
# Se elimina el primer deposito (el de Matias Morales)
btn_eliminar_deposito = driver.find_elements(By.XPATH, "//div[@id='listaDepositos']//button[text()='Eliminar']")
btn_eliminar_deposito[0].click()

# Comprobar que queda un solo deposito en la lista
lista_depositos = driver.find_elements(By.CSS_SELECTOR, "#listaDepositos .card")
assert len(lista_depositos) == 1, "El deposito no se elimino"
time.sleep(3)  # CAPTURA 10: deposito eliminado (queda uno)

# ---------- VER EL REGISTRO DE DEPOSITOS ELIMINADOS ----------
btn_menu_eliminados.click()

# Comprobar el deposito eliminado y su fecha de eliminacion
lista_eliminados = driver.find_elements(By.CSS_SELECTOR, "#listaEliminados .card")
assert len(lista_eliminados) == 1, "No se registro el deposito eliminado"
assert "Matias Morales" in lista_eliminados[0].text
assert "Eliminado el:" in lista_eliminados[0].text
time.sleep(3)  # CAPTURA 11: deposito eliminado en la lista de eliminados

# ---------- COMPROBAR EL ESTADO FINAL DEL SISTEMA ----------
estado_final = driver.execute_script(
    "return {clientes: cache.clientes.length, cuentas: cache.cuentas.length, "
    "depositos: cache.depositos.length, eliminados: cache.eliminados.length};"
)
assert estado_final == {"clientes": 2, "cuentas": 3, "depositos": 1, "eliminados": 1}, estado_final

# ---------- CERRAR EL NAVEGADOR ----------
driver.quit()
