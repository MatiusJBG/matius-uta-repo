@echo off
echo ============================================================================
echo  Iniciando servicios necesarios para APE 5 (Instancia TABULAR)
echo  - SQL Server Browser (SQLBrowser)
echo  - SQL Server Engine (MSSQL$TABULAR)
echo  - SQL Server Analysis Services Tabular (MSOLAP$TABULAR)
echo ============================================================================
echo.
sc config SQLBrowser start= auto >nul 2>&1
net start SQLBrowser
net start "MSSQL$TABULAR"
net start "MSOLAP$TABULAR"
echo.
echo Verificando estado:
sc query SQLBrowser | findstr /I "STATE"
sc query "MSSQL$TABULAR" | findstr /I "STATE"
sc query "MSOLAP$TABULAR" | findstr /I "STATE"
echo.
echo ============================================================================
echo  Listo! Ya puedes cerrar esta ventana y avisarme en el chat.
echo ============================================================================
pause
