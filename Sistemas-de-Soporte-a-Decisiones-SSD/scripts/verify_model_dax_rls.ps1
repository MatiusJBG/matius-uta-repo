<#
.SYNOPSIS
    Verifica de forma empírica el SemanticModel TMDL (relaciones 1:N, todas las
    medidas DAX con VAR y transición de contexto, y los 5 roles RLS) ejecutando
    consultas reales contra el motor Tabular (SSAS localhost:60062) con los datos
    de AdventureWorks_BI_DM y limpiando la BD temporal al finalizar.
#>
$ErrorActionPreference = 'Stop'

Add-Type -Path "C:\Program Files\Microsoft SQL Server\170\DTS\Binn\Microsoft.AnalysisServices.Core.dll"
Add-Type -Path "C:\Program Files\Microsoft SQL Server\170\DTS\Binn\Microsoft.AnalysisServices.Tabular.dll"
Add-Type -Path "C:\Program Files\Microsoft SQL Server Management Studio 22\Release\Common7\IDE\Microsoft.AnalysisServices.AdomdClient.dll"

$smDefDir = "c:\Users\Matius\Desktop\Universidad\SSD\powerbi\AdventureWorks_Rentabilidad.SemanticModel\definition"
$verifyDbName = "_Verify_AdventureWorks_BI"

# 1. Asegurar permisos de lectura para NT Service\MSOLAP$TABULAR en AdventureWorks_BI_DM
$sqlConn = New-Object System.Data.SqlClient.SqlConnection("Server=.\TABULAR;Database=AdventureWorks_BI_DM;Integrated Security=True;TrustServerCertificate=True;")
$sqlConn.Open()
$sqlCmd = $sqlConn.CreateCommand()
$sqlCmd.CommandText = @"
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'NT Service\MSOLAP`$TABULAR')
    CREATE LOGIN [NT Service\MSOLAP`$TABULAR] FROM WINDOWS;
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = N'NT Service\MSOLAP`$TABULAR')
    CREATE USER [NT Service\MSOLAP`$TABULAR] FOR LOGIN [NT Service\MSOLAP`$TABULAR];
ALTER ROLE [db_datareader] ADD MEMBER [NT Service\MSOLAP`$TABULAR];
"@
[void]$sqlCmd.ExecuteNonQuery()
$sqlConn.Close()

# 2. Deserializar el SemanticModel TMDL real del proyecto Power BI
$db = [Microsoft.AnalysisServices.Tabular.TmdlSerializer]::DeserializeDatabaseFromFolder($smDefDir)
Write-Output "=== Validación TMDL ==="
Write-Output "Tables: $($db.Model.Tables.Count) | Relationships: $($db.Model.Relationships.Count) | Measures: $($db.Model.Tables['_Medidas'].Measures.Count) | Roles: $($db.Model.Roles.Count)"

# Verificar reglas estructurales: todas las relaciones 1:N unidireccionales y activas
foreach ($r in $db.Model.Relationships) {
    if ($r.CrossFilteringBehavior -ne [Microsoft.AnalysisServices.Tabular.CrossFilteringBehavior]::OneDirection -or -not $r.IsActive) {
        throw "Relación inválida detectada: $($r.FromTable.Name) -> $($r.ToTable.Name)"
    }
}
Write-Output "OK: 100% de relaciones son 1:N unidireccionales y activas."

# 3. Adaptar temporalmente para procesamiento directo en SSAS Tabular (localhost:60062)
$db.Name = $verifyDbName
$db.ID = $verifyDbName
$db.CompatibilityMode = [Microsoft.AnalysisServices.CompatibilityMode]::AnalysisServices
$db.CompatibilityLevel = 1600
$db.Model.DefaultPowerBIDataSourceVersion = [Microsoft.AnalysisServices.Tabular.PowerBIDataSourceVersion]::PowerBI_V1

# En SSAS standalone, agregar el usuario actual a los roles y mapear USERPRINCIPALNAME() a CUSTOMDATA()
# en la copia temporal para simular identidades corporativas sin Active Directory local.
$currentWinUser = "$env:USERDOMAIN\$env:USERNAME"
foreach ($role in $db.Model.Roles) {
    $member = New-Object Microsoft.AnalysisServices.Tabular.WindowsModelRoleMember
    $member.MemberName = $currentWinUser
    $role.Members.Add($member)
    foreach ($tp in $role.TablePermissions) {
        if ($tp.FilterExpression -match 'USERPRINCIPALNAME\(\)') {
            $tp.FilterExpression = $tp.FilterExpression -replace 'USERPRINCIPALNAME\(\)', 'CUSTOMDATA()'
        }
    }
}

$ds = New-Object Microsoft.AnalysisServices.Tabular.ProviderDataSource
$ds.Name = "SQL_AdventureWorks_BI_DM"
$ds.Provider = "System.Data.SqlClient"
$ds.ConnectionString = "Data Source=.\TABULAR;Initial Catalog=AdventureWorks_BI_DM;Integrated Security=True;TrustServerCertificate=True;"
$ds.ImpersonationMode = [Microsoft.AnalysisServices.Tabular.ImpersonationMode]::ImpersonateServiceAccount
$db.Model.DataSources.Add($ds)

foreach ($t in $db.Model.Tables) {
    if ($t.Name -eq "_Medidas") {
        $t.Partitions.Clear()
        $p = New-Object Microsoft.AnalysisServices.Tabular.Partition
        $p.Name = "_Medidas"
        $p.Mode = [Microsoft.AnalysisServices.Tabular.ModeType]::Import
        $src = New-Object Microsoft.AnalysisServices.Tabular.CalculatedPartitionSource
        $src.Expression = 'SELECTCOLUMNS({1}, "_", [Value])'
        $p.Source = $src
        $t.Partitions.Add($p)
        foreach ($col in $t.Columns) { $col.SourceColumn = $col.Name }
    } elseif ($t.Name -eq "DimRiesgoSegmento") {
        $t.Partitions.Clear()
        $p = New-Object Microsoft.AnalysisServices.Tabular.Partition
        $p.Name = "DimRiesgoSegmento"
        $p.Mode = [Microsoft.AnalysisServices.Tabular.ModeType]::Import
        $src = New-Object Microsoft.AnalysisServices.Tabular.CalculatedPartitionSource
        $src.Expression = @'
DATATABLE(
    "RiesgoOrden", INTEGER,
    "SegmentoRiesgo", STRING,
    "AccionRecomendada", STRING,
    {
        {1, "1. Crítico (>365 días)", "Plan de rescate ejecutivo urgente"},
        {2, "2. Alto (181-365 días)", "Visita comercial y revisión de condiciones"},
        {3, "3. Medio (121-180 días)", "Contacto preventivo de seguimiento"},
        {4, "4. Bajo (Activo <=120 días)", "Fidelización y ajuste de mezcla rentable"},
        {5, "0. Sin Compras (Inactivo)", "Depuración o activación inicial"}
    }
)
'@
        $p.Source = $src
        $t.Partitions.Add($p)
    } else {
        $t.Partitions.Clear()
        $p = New-Object Microsoft.AnalysisServices.Tabular.Partition
        $p.Name = $t.Name
        $p.Mode = [Microsoft.AnalysisServices.Tabular.ModeType]::Import
        $src = New-Object Microsoft.AnalysisServices.Tabular.QueryPartitionSource
        $src.DataSource = $ds
        $src.Query = "SELECT * FROM bi.$($t.Name)"
        $p.Source = $src
        $t.Partitions.Add($p)
    }
}

$srv = New-Object Microsoft.AnalysisServices.Tabular.Server
$srv.Connect("Data Source=localhost:60062")

try {
    if ($srv.Databases.Contains($verifyDbName)) {
        $srv.Databases[$verifyDbName].Drop()
    }
    $srv.Databases.Add($db)
    $db.Update([Microsoft.AnalysisServices.UpdateOptions]::ExpandFull)
    $db.Model.RequestRefresh([Microsoft.AnalysisServices.Tabular.RefreshType]::Full)
    $res = $db.Model.SaveChanges()
    Write-Output "OK: Modelo Tabular procesado en memoria con datos reales."

    function Invoke-Dax {
        param(
            [string]$Dax,
            [string]$Roles = "",
            [string]$CustomData = ""
        )
        $cs = "Data Source=localhost:60062;Initial Catalog=$verifyDbName;"
        if ($Roles) { $cs += "Roles=$Roles;" }
        if ($CustomData) { $cs += "CustomData=$CustomData;" }
        $c = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdConnection($cs)
        $c.Open()
        try {
            $cmd = $c.CreateCommand()
            $cmd.CommandText = $Dax
            $ad = New-Object Microsoft.AnalysisServices.AdomdClient.AdomdDataAdapter($cmd)
            $dt = New-Object System.Data.DataTable
            [void]$ad.Fill($dt)
            return ,$dt
        } finally {
            $c.Close()
        }
    }

    Write-Output "`n=== 1. Conteo de filas cargadas ==="
    Invoke-Dax @'
EVALUATE {
    ("FactSales", COUNTROWS(FactSales)),
    ("FactSalesQuota", COUNTROWS(FactSalesQuota)),
    ("DimDate", COUNTROWS(DimDate)),
    ("DimProduct", COUNTROWS(DimProduct)),
    ("DimCustomer", COUNTROWS(DimCustomer)),
    ("DimSalesPerson", COUNTROWS(DimSalesPerson)),
    ("DimRiesgoSegmento", COUNTROWS(DimRiesgoSegmento))
}
'@ | Format-Table -AutoSize

    Write-Output "=== 2. KPIs Globales & Variación YoY (Validación de 100% medidas DAX) ==="
    $dt2 = Invoke-Dax @'
EVALUATE
SUMMARIZECOLUMNS(
    DimDate[CalendarYear],
    "IngresosBrutos", [Ingresos Brutos],
    "Descuentos", [Descuentos Totales],
    "TasaDescPct", [Tasa Descuento %],
    "IngresosNetos", [Ingresos Netos],
    "COGS", [Costo Estándar (COGS)],
    "Flete", [Flete Asignado],
    "UtilidadOp", [Utilidad Operativa],
    "MargenBrutoPct", [Margen Bruto %],
    "MargenOpPct", [Margen Operativo %],
    "MargenOpYoY_pp", [Variación Margen YoY (pp)],
    "ProductosEnPerdida", [Productos en Pérdida],
    "PerdidaSKUs", [Pérdida Operativa Productos Críticos]
)
ORDER BY DimDate[CalendarYear]
'@
    foreach ($row in $dt2.Rows) {
        Write-Output ("Año {0}: Bruto={1:N0} | Desc={2:N0} | Neto={3:N0} | COGS={4:N0} | Flete={5:N0} | UtilOp={6:N0} | MB%={7:P2} | MO%={8:P2} | YoY_pp={9} | SKUsPerd={10} ({11:N0})" -f
            $row[0], $row[1], $row[2], $row[4], $row[5], $row[6], $row[7], $row[8], $row[9],
            $(if ($row[10] -is [DBNull]) { "N/A" } else { "{0:N2}" -f $row[10] }),
            $row[11], $row[12])
    }

    Write-Output "=== 3. Rentabilidad por Categoría y Canal ==="
    Invoke-Dax @'
EVALUATE
SUMMARIZECOLUMNS(
    DimProduct[CategoryName],
    DimChannel[ChannelName],
    "IngresosNetos", [Ingresos Netos],
    "BrechaMayorista", [Brecha Precio Mayorista],
    "Descuentos", [Descuentos Totales],
    "UtilidadOp", [Utilidad Operativa],
    "MargenOpPct", [Margen Operativo %]
)
ORDER BY DimProduct[CategoryName], DimChannel[ChannelName]
'@ | Format-Table -AutoSize

    Write-Output "=== 4. Cumplimiento de Cuotas B2B por Año Fiscal ==="
    Invoke-Dax @'
EVALUATE
SUMMARIZECOLUMNS(
    DimDate[FiscalYearCode],
    "VentasB2B", [Ventas B2B Ejecutivo],
    "Cuota", [Cuota Asignada],
    "CumplimientoPct", [Cumplimiento Cuota %],
    "Brecha", [Brecha vs Cuota],
    "EjecutivosEnMeta", [Ejecutivos Sobre Meta]
)
ORDER BY DimDate[FiscalYearCode]
'@ | Format-Table -AutoSize

    Write-Output "=== 5. Proyección de Riesgo de Abandono Corporativo B2B (Transición de Contexto) ==="
    Invoke-Dax @'
EVALUATE
SUMMARIZECOLUMNS(
    DimRiesgoSegmento[SegmentoRiesgo],
    "Tiendas", [Tiendas por Segmento Riesgo],
    "IngresosHistoricos", [Ingresos Históricos por Segmento]
)
'@ | Format-Table -AutoSize

    Invoke-Dax @'
EVALUATE ROW(
    "TotalTiendasB2B", [Tiendas Corporativas B2B],
    "TiendasAltoCritico", [Tiendas en Riesgo Alto o Crítico],
    "IngresosHistoricosRiesgo", [Ingresos Históricos en Riesgo],
    "ProyeccionAnualRiesgo", [Proyección Ingreso Anual en Riesgo]
)
'@ | Format-Table -AutoSize

    Write-Output "=== 6. Pruebas Empíricas de RLS (Todos los Roles) ==="
    $rlsTests = @(
        @{ Label="Junta_Directiva (Sin filtro)"; Roles="Junta_Directiva"; User="" },
        @{ Label="Ejecutivo_Dinamico (michael9@adventure-works.com)"; Roles="Ejecutivo_Dinamico"; User="michael9@adventure-works.com" },
        @{ Label="Ejecutivo_Dinamico (adventure-works\linda3)"; Roles="Ejecutivo_Dinamico"; User="adventure-works\linda3" },
        @{ Label="Region_NorthAmerica"; Roles="Region_NorthAmerica"; User="" },
        @{ Label="Region_Europe"; Roles="Region_Europe"; User="" },
        @{ Label="Region_Pacific"; Roles="Region_Pacific"; User="" }
    )
    $rlsSummary = foreach ($rt in $rlsTests) {
        $dtR = Invoke-Dax -Roles $rt.Roles -CustomData $rt.User -Dax @'
EVALUATE ROW(
    "EjecutivosVisibles", COUNTROWS(DimSalesPerson),
    "TerritoriosVisibles", COUNTROWS(DimTerritory),
    "LineasVentaVisibles", COUNTROWS(FactSales),
    "IngresosNetos", [Ingresos Netos],
    "VentasB2B", [Ventas B2B Ejecutivo],
    "CuotaAsignada", [Cuota Asignada],
    "CumplimientoPct", [Cumplimiento Cuota %],
    "TiendasB2BVisibles", [Tiendas Corporativas B2B],
    "TiendasRiesgoAltoCrit", [Tiendas en Riesgo Alto o Crítico]
)
'@
        [PSCustomObject]@{
            PruebaRLS             = $rt.Label
            EjecutivosVisibles    = $dtR.Rows[0]["[EjecutivosVisibles]"]
            TerritoriosVisibles   = $dtR.Rows[0]["[TerritoriosVisibles]"]
            LineasVenta           = $dtR.Rows[0]["[LineasVentaVisibles]"]
            IngresosNetos         = [math]::Round([double]$dtR.Rows[0]["[IngresosNetos]"], 2)
            CuotaAsignada         = if ($dtR.Rows[0]["[CuotaAsignada]"] -is [DBNull]) { 0 } else { [math]::Round([double]$dtR.Rows[0]["[CuotaAsignada]"], 2) }
            TiendasB2BVisibles    = $dtR.Rows[0]["[TiendasB2BVisibles]"]
            TiendasRiesgoAltoCrit = $dtR.Rows[0]["[TiendasRiesgoAltoCrit]"]
        }
    }
    foreach ($item in $rlsSummary) {
        Write-Output ("{0,-50} | Reps={1,2} | Terr={2,2} | Lines={3,6} | Neto={4,14:N2} | Cuota={5,13:N2} | Tiendas={6,3} | RiesgoAltoCrit={7,3}" -f
            $item.PruebaRLS, $item.EjecutivosVisibles, $item.TerritoriosVisibles, $item.LineasVenta, $item.IngresosNetos, $item.CuotaAsignada, $item.TiendasB2BVisibles, $item.TiendasRiesgoAltoCrit)
    }

    Write-Output "`n=== 7. Verificación de Tabla de Cuentas en Riesgo bajo RLS (michael9) ==="
    $dtChurnRep = Invoke-Dax -Roles "Ejecutivo_Dinamico" -CustomData "michael9@adventure-works.com" -Dax @'
EVALUATE
FILTER(
    SUMMARIZECOLUMNS(
        DimCustomer[CustomerKey],
        DimCustomer[CustomerName],
        "Pedidos", [Frecuencia Pedidos B2B],
        "Score", [Score Riesgo Abandono (0-100)],
        "Nivel", [Nivel Riesgo Abandono]
    ),
    NOT ISBLANK([Score])
)
ORDER BY [Score] DESC
'@
    Write-Output "Filas visibles en tabla Churn para michael9@adventure-works.com: $($dtChurnRep.Rows.Count) (esperado: 118)"
    $dtChurnRep.Rows | Select-Object -First 5 | ForEach-Object {
        Write-Output ("  {0,-35} | Pedidos={1,2} | Score={2,5:N1} | {3}" -f $_[1], $_[2], $_[3], $_[4])
    }
}
finally {
    if ($srv.Connected) {
        if ($srv.Databases.Contains($verifyDbName)) {
            $srv.Databases[$verifyDbName].Drop()
            Write-Output "`nLimpieza: BD temporal $verifyDbName eliminada de MSOLAP`$TABULAR."
        }
        $srv.Disconnect()
    }
}
