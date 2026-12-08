@echo off
echo ============================================================================
echo  Instalando los 5 manifiestos oficiales de SSIS en Visual Studio 2026
echo  Instancia VS: f0d4a06f
echo ============================================================================
"C:\ProgramData\Package Cache\095E3A19B409456C0A5B4E4C276C7C66413ABCE3\ISVsixPreInstall.exe" /instanceIds:f0d4a06f /log:"%TEMP%\ISVsixPreInstall_manual.log"
echo.
echo Actualizando configuracion de Visual Studio...
"C:\Program Files\Microsoft Visual Studio\18\Community\Common7\IDE\devenv.exe" /updateconfiguration
echo.
echo ============================================================================
echo  Listo! Ya puedes cerrar esta ventana y avisarme en el chat.
echo ============================================================================
pause
