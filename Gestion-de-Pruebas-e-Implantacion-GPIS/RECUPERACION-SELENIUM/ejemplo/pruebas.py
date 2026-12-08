from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.support.select import Select
from datetime import date, timedelta
import time 
driver = webdriver.Chrome()
driver.get("file:///C:/Users/Matius/Desktop/Universidad/GESTION/pruebas/index.html")
time.sleep(2)
cedula = driver.find_element(By.ID,"cedula")
cedula.send_keys("1500973183")
driver.find_element(By.ID,"name").send_keys("Jose")
driver.find_element(By.ID,"lastname").send_keys("Mera")
driver.find_element(By.ID,"salary").send_keys("2000")
cargo = Select(driver.find_element(By.ID,"position")).select_by_visible_text("Vendedor")
driver.find_element(By.XPATH,"//button[text()='Guardar']").click()

##GUARDAR OTRO
cedula.send_keys("1500973185")
driver.find_element(By.ID,"name").send_keys("Roberto")
driver.find_element(By.ID,"lastname").send_keys("Musso")
driver.find_element(By.ID,"salary").send_keys("100000")
cargo = Select(driver.find_element(By.ID,"position")).select_by_index(2)
driver.find_element(By.XPATH,"//button[text()='Guardar']").click()
time.sleep(3)
driver.find_elements(By.XPATH,"//button[text()='Editar']")[1].click()
cedula_editada = driver.find_element(By.ID,"cedula").get_attribute("value")
nombre = driver.find_element(By.ID,"name")
nombre.clear()
nombre.send_keys("Jhon")
driver.find_element(By.XPATH,"//button[text()='Guardar']").click()

driver.find_element(
    By.XPATH, "//button[@onclick=\"showSection('vacations')\"]"
).click()

empleado = Select(driver.find_element(By.ID, "vacEmp"))
empleado.select_by_visible_text(f"{cedula_editada} - Jhon Musso")
indice_empleado = int(empleado.first_selected_option.get_attribute("value"))

fecha_inicio = date.today() + timedelta(days=1)
fecha_fin = fecha_inicio + timedelta(days=3)
motivo = "Prueba automatizada de solicitud de vacaciones"
driver.find_element(By.ID, "startDate").send_keys(fecha_inicio.strftime("%d/%m/%Y"))
driver.find_element(By.ID, "endDate").send_keys(fecha_fin.strftime("%d/%m/%Y"))
driver.find_element(By.ID, "reason").send_keys(motivo)
driver.find_element(
    By.XPATH, "//button[@onclick='requestVacation()']"
).click()

alerta = driver.switch_to.alert
assert alerta.text == "Solicitud registrada"
alerta.accept()

solicitudes = driver.execute_script(
    "return JSON.parse(localStorage.getItem('vacations') || '[]');"
)
ultima_solicitud = solicitudes[-1]
assert ultima_solicitud == {
    "empIndex": indice_empleado,
    "start": fecha_inicio.isoformat(),
    "end": fecha_fin.isoformat(),
    "reason": motivo,
    "status": "Pendiente",
}, f"Solicitud guardada con valores inesperados: {ultima_solicitud}"
assert driver.find_element(By.ID, "vacEmp").get_attribute("value") == ""
driver.quit()
