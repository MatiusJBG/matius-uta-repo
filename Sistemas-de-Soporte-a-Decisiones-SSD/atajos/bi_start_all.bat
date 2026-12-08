@echo off
title Atajo BI - Iniciar Servicios SQL, SSAS y SSIS en DESTROYER

:: Auto-elevacion UAC si no se ejecuta como Administrador
net session >nul 2>&1
if %errorLevel% neq 0 (
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

echo ==============================================================
echo  Iniciando servicios BI en DESTROYER (SQL + SSAS + SSIS)
echo ==============================================================
for %%S in (SQLBrowser MSSQL$TABULAR MSOLAP$TABULAR MSSQL$MULTIDIMENSIONAL MSOLAP$MULTIDIMENSIONAL MsDtsServer170) do (
    echo [*] Verificando servicio %%S ...
    net start "%%S" >nul 2>&1
)

echo.
powershell -ExecutionPolicy Bypass -File "c:\Users\Matius\Desktop\Universidad\SSD\atajos\bi_status.ps1"
pause
