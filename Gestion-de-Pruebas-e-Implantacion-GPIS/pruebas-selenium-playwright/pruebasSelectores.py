from selenium import webdriver
from selenium.webdriver.common.by import By
from selenium.webdriver.support.select import Select
import time 
driver = webdriver.Chrome()
driver.get("file:///C:/Users/Matius/Desktop/Universidad/GESTION/pruebas/index.html")
driver.find_element(By.CSS_SELECTOR,"#cedula").send_keys("1500973186")
driver.find_element(By.CSS_SELECTOR,"#name").send_keys("Jhon")
driver.find_element(By.CSS_SELECTOR,"#lastname").send_keys("Jumbo")
driver.find_element(By.CSS_SELECTOR,"#salary").send_keys("1000")
Select(driver.find_element(By.CSS_SELECTOR,"#position")).select_by_index(1)

driver.find_element(By.CSS_SELECTOR,"button[onclick='saveEmploye()]'").click()


time.sleep(3)