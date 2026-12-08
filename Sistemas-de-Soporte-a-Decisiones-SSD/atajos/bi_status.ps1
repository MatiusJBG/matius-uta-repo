<#
.SYNOPSIS
    Panel de Indicadores en Tiempo Real del Entorno BI en DESTROYER.
    Verifica servicios SQL/SSAS/SSIS, bases de datos, cubos Tabular y rutas de herramientas.
#>
$ErrorActionPreference = "SilentlyContinue"

Write-Host ""
Write-Host "==================================================================" -ForegroundColor Cyan
Write-Host "   INDICADORES DE ENTORNO BI — DESTROYER (UTA FISEI - SSD)" -ForegroundColor Cyan
Write-Host "==================================================================" -ForegroundColor Cyan

# 1. Servicios Windows BI
Write-Host "`n[1/4] SERVICIOS SQL SERVER / SSAS / SSIS:" -ForegroundColor Yellow
$services = @(
    @{ Name="SQLBrowser";             Rol="Descubrimiento de instancias nombradas" },
    @{ Name="MSSQL`$TABULAR";         Rol="Motor SQL (AdventureWorksDW2025, BI_DM)" },
    @{ Name="MSOLAP`$TABULAR";        Rol="SSAS Tabular 1600 (VertiPaq en memoria)" },
    @{ Name="MSSQL`$MULTIDIMENSIONAL";Rol="Motor SQL (SSIS APE 4 / ETL_APE)" },
    @{ Name="MSOLAP`$MULTIDIMENSIONAL";Rol="SSAS Multidimensional" },
    @{ Name="MsDtsServer170";         Rol="SQL Server Integration Services 17.0" }
)

$svcReport = foreach ($s in $services) {
    $obj = Get-Service -Name $s.Name
    $st = if ($obj) { $obj.Status.ToString() } else { "NO INSTALADO" }
    $ind = if ($st -eq "Running") { "[OK]" } else { "[DETENIDO]" }
    [PSCustomObject]@{
        Indicador = $ind
        Servicio  = $s.Name
        Estado    = $st
        Rol       = $s.Rol
    }
}
$svcReport | Format-Table -AutoSize

# 2. Bases de Datos en Instancias SQL
Write-Host "[2/4] BASES DE DATOS ACTIVAS:" -ForegroundColor Yellow
foreach ($inst in @("DESTROYER\TABULAR", "DESTROYER\MULTIDIMENSIONAL")) {
    $dbs = sqlcmd -S $inst -E -f 65001 -h -1 -W -Q "SET NOCOUNT ON; SELECT name COLLATE DATABASE_DEFAULT + ' (' + state_desc COLLATE DATABASE_DEFAULT + ')' FROM sys.databases WHERE database_id > 4 ORDER BY name;" 2>$null
    if ($dbs) {
        $list = ($dbs | Where-Object { $_.Trim() -ne "" }) -join ", "
        Write-Host ("  [OK] {0,-28} -> {1}" -f $inst, $list) -ForegroundColor Green
    } else {
        Write-Host ("  [X]  {0,-28} -> Sin respuesta (revisar servicio)" -f $inst) -ForegroundColor Red
    }
}

# 3. Cubos Tabular en MSOLAP$TABULAR (via TOM)
Write-Host "`n[3/4] MODELOS DESPLEGADOS EN SSAS TABULAR (DESTROYER\TABULAR):" -ForegroundColor Yellow
$tomCore = "C:\Program Files\Microsoft SQL Server\170\DTS\Binn\Microsoft.AnalysisServices.Core.dll"
$tomTab  = "C:\Program Files\Microsoft SQL Server\170\DTS\Binn\Microsoft.AnalysisServices.Tabular.dll"
if ((Test-Path $tomCore) -and (Test-Path $tomTab)) {
    try {
        Add-Type -Path $tomCore
        Add-Type -Path $tomTab
        $srv = New-Object Microsoft.AnalysisServices.Tabular.Server
        $srv.Connect("Data Source=DESTROYER\TABULAR")
        if ($srv.Databases.Count -gt 0) {
            foreach ($db in $srv.Databases) {
                $tCount = if ($db.Model) { $db.Model.Tables.Count } else { 0 }
                Write-Host ("  [OK] Cubo: {0,-34} | Compat: {1} | Tablas: {2}" -f $db.Name, $db.CompatibilityLevel, $tCount) -ForegroundColor Green
            }
        } else {
            Write-Host "  [!] Ningun modelo desplegado en DESTROYER\TABULAR." -ForegroundColor DarkYellow
        }
        $srv.Disconnect()
    } catch {
        Write-Host "  [X] No se pudo conectar a MSOLAP`$TABULAR: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# 4. Herramientas, Ensamblados y Recursos Clave
Write-Host "`n[4/4] RUTAS PRE-VERIFICADAS DE HERRAMIENTAS:" -ForegroundColor Yellow
$tools = @(
    @{ Nombre="Visual Studio 2026 (f0d4a06f)"; Ruta="C:\Program Files\Microsoft Visual Studio\18\Community\Common7\IDE\devenv.exe" },
    @{ Nombre="Power BI Desktop (Store)";      Ruta="C:\Users\Matius\AppData\Local\Microsoft\WindowsApps\PBIDesktopStore.exe" },
    @{ Nombre="DTExec 64-bit (SSIS 17.0)";     Ruta="C:\Program Files\Microsoft SQL Server\170\DTS\Binn\DTExec.exe" },
    @{ Nombre="TOM Tabular DLL";               Ruta=$tomTab },
    @{ Nombre="windows-mcp v0.8.5";            Ruta="C:\Users\Matius\.local\bin\windows-mcp.exe" },
    @{ Nombre="Logos UTA / FISEI";             Ruta="c:\Users\Matius\Desktop\Universidad\SSD\APE6_PowerBI_AdventureWorksDW\capturas\logos\uta.png" }
)
foreach ($t in $tools) {
    $ok = Test-Path $t.Ruta
    $tag = if ($ok) { "[OK]" } else { "[FALTA]" }
    $color = if ($ok) { "Green" } else { "Red" }
    Write-Host ("  {0,-7} {1,-32} -> {2}" -f $tag, $t.Nombre, $t.Ruta) -ForegroundColor $color
}
Write-Host ""
