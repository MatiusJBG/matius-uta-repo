from playwright.sync_api import sync_playwright
import time
with sync_playwright() as p:
    browser = p.chromium.launch(headless=False)
    page = browser.new_page()
    page.goto("file:///c%3A/Users/User/Music/GESTION/Selenium/index%20%281%29.html")
    print(page.title())
    page.locator("#cedula").fill("1234567891")
    page.locator("#name").fill("Robertooo")
    page.locator("#lastname").fill("Aveces lo que dice el alma puede estar en lo cierto")
    page.locator("#salary").fill("12")
    page.locator("#position").select_option(index=2)
    #page.locator("//button[text()='Guardar']").click()
    page.get_by_role("button",name="Guardar").click()
    time.sleep(2)
    page.locator("#employeeTable tr:nth-child(1) button:nth-child(1)").click()
    page.locator("#name").fill("Matiuss")
    page.get_by_role("button",name="Guardar").click()
    time.sleep(5)
    page.once("dialog", lambda dialog:dialog.accept())
    page.locator("#employeeTable tr").nth(1).locator("button").nth(0).click()
    time.sleep(5)
    browser.close()

