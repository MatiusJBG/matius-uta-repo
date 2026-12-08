<#
.SYNOPSIS
    Genera el Proyecto Power BI (.pbip) completo (SemanticModel en TMDL + Report en PBIR)
    conectado a la base de datos SQL Server AdventureWorks_BI_DM en .\TABULAR.
#>
$ErrorActionPreference = 'Stop'

Add-Type -Path "C:\Program Files\Microsoft SQL Server\170\DTS\Binn\Microsoft.AnalysisServices.Core.dll"
Add-Type -Path "C:\Program Files\Microsoft SQL Server\170\DTS\Binn\Microsoft.AnalysisServices.Tabular.dll"
Add-Type -AssemblyName System.IO.Compression.FileSystem

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$rootDir = "c:\Users\Matius\Desktop\Universidad\SSD\powerbi"
$pbipName = "AdventureWorks_Rentabilidad"
$smDir = Join-Path $rootDir "$pbipName.SemanticModel"
$smDefDir = Join-Path $smDir "definition"
$repDir = Join-Path $rootDir "$pbipName.Report"
$repDefDir = Join-Path $repDir "definition"
$themeDir = Join-Path $repDir "StaticResources\SharedResources\BaseThemes"

if (Test-Path $rootDir) {
    Remove-Item $rootDir -Recurse -Force
}
New-Item -ItemType Directory -Path $smDefDir, $repDefDir, $themeDir -Force | Out-Null

# ==============================================================================
# 1. Archivo .pbip y definition.pbism / definition.pbir
# ==============================================================================
$pbipJson = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/pbip/pbipProperties/1.0.0/schema.json",
  "version": "1.0",
  "artifacts": [
    {
      "report": {
        "path": "AdventureWorks_Rentabilidad.Report"
      }
    }
  ],
  "settings": {
    "enableAutoRecovery": true
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $rootDir "$pbipName.pbip"), $pbipJson, $utf8NoBom)

$pbismJson = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/item/semanticModel/definitionProperties/1.0.0/schema.json",
  "version": "4.2",
  "settings": {}
}
'@
[System.IO.File]::WriteAllText((Join-Path $smDir "definition.pbism"), $pbismJson, $utf8NoBom)

$pbirJson = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definitionProperties/2.0.0/schema.json",
  "version": "4.0",
  "datasetReference": {
    "byPath": {
      "path": "../AdventureWorks_Rentabilidad.SemanticModel"
    }
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $repDir "definition.pbir"), $pbirJson, $utf8NoBom)

# Copiar tema base Fluent2-CY26SU10.json desde Clase.pbix si existe (garantiza compatibilidad exacta)
$clasePbix = "C:\Users\Matius\Downloads\Clase.pbix"
$themePath = Join-Path $themeDir "Fluent2-CY26SU10.json"
if (Test-Path $clasePbix) {
    $zip = [System.IO.Compression.ZipFile]::OpenRead($clasePbix)
    $themeEntry = $zip.GetEntry("Report/StaticResources/SharedResources/BaseThemes/Fluent2-CY26SU10.json")
    if ($themeEntry) {
        $sr = New-Object System.IO.StreamReader($themeEntry.Open(), $utf8NoBom)
        [System.IO.File]::WriteAllText($themePath, $sr.ReadToEnd(), $utf8NoBom)
        $sr.Close()
    }
    $zip.Dispose()
}

# ==============================================================================
# 2. Construcción del Modelo Semántico (TOM -> TMDL)
# ==============================================================================
$db = New-Object Microsoft.AnalysisServices.Tabular.Database
$db.Name = $pbipName
$db.ID = $pbipName
$db.CompatibilityLevel = 1606
$db.CompatibilityMode = [Microsoft.AnalysisServices.CompatibilityMode]::PowerBI
$db.Language = 2058

$model = New-Object Microsoft.AnalysisServices.Tabular.Model
$model.Name = "Model"
$model.Culture = "es-MX"
$model.DefaultPowerBIDataSourceVersion = [Microsoft.AnalysisServices.Tabular.PowerBIDataSourceVersion]::PowerBI_V3
$model.SourceQueryCulture = "es-EC"
$model.DataAccessOptions.LegacyRedirects = $true
$model.DataAccessOptions.ReturnErrorValuesAsNull = $true

$annTimeIntel = New-Object Microsoft.AnalysisServices.Tabular.Annotation
$annTimeIntel.Name = "__PBI_TimeIntelligenceEnabled"
$annTimeIntel.Value = "0"
$model.Annotations.Add($annTimeIntel)

$culture = New-Object Microsoft.AnalysisServices.Tabular.Culture
$culture.Name = "es-MX"
$model.Cultures.Add($culture)

$db.Model = $model

# Helpers para construir tablas, columnas, particiones M, medidas y relaciones
function New-MTable {
    param(
        [string]$TableName,
        [string]$SchemaItem,
        [array]$Columns,
        [string]$Description = "",
        [bool]$IsHidden = $false,
        [string]$DataCategory = ""
    )
    $t = New-Object Microsoft.AnalysisServices.Tabular.Table
    $t.Name = $TableName
    $t.LineageTag = [guid]::NewGuid().ToString()
    $t.Description = $Description
    $t.IsHidden = $IsHidden
    if ($DataCategory) { $t.DataCategory = $DataCategory }

    foreach ($cDef in $Columns) {
        $col = New-Object Microsoft.AnalysisServices.Tabular.DataColumn
        $col.Name = $cDef.Name
        $col.SourceColumn = $cDef.Name
        $col.DataType = $cDef.Type
        $col.LineageTag = [guid]::NewGuid().ToString()
        $col.SummarizeBy = [Microsoft.AnalysisServices.Tabular.AggregateFunction]::None
        if ($cDef.ContainsKey("Format") -and $cDef.Format) { $col.FormatString = $cDef.Format }
        if ($cDef.ContainsKey("Hidden") -and $cDef.Hidden) { $col.IsHidden = $true }
        if ($cDef.ContainsKey("IsKey") -and $cDef.IsKey) { $col.IsKey = $true }
        if ($cDef.ContainsKey("SummarizeBy")) { $col.SummarizeBy = $cDef.SummarizeBy }
        if ($cDef.ContainsKey("Description")) { $col.Description = $cDef.Description }
        $t.Columns.Add($col)
    }

    $part = New-Object Microsoft.AnalysisServices.Tabular.Partition
    $part.Name = $TableName
    $part.Mode = [Microsoft.AnalysisServices.Tabular.ModeType]::Import
    $mSrc = New-Object Microsoft.AnalysisServices.Tabular.MPartitionSource
    $mSrc.Expression = @"
let
    Origen = Sql.Database(".\TABULAR", "AdventureWorks_BI_DM"),
    Tabla = Origen{[Schema="bi",Item="$SchemaItem"]}[Data]
in
    Tabla
"@
    $part.Source = $mSrc
    $t.Partitions.Add($part)

    $ann = New-Object Microsoft.AnalysisServices.Tabular.Annotation
    $ann.Name = "PBI_ResultType"
    $ann.Value = "Table"
    $t.Annotations.Add($ann)

    return $t
}

$DT_Int   = [Microsoft.AnalysisServices.Tabular.DataType]::Int64
$DT_Str   = [Microsoft.AnalysisServices.Tabular.DataType]::String
$DT_Dec   = [Microsoft.AnalysisServices.Tabular.DataType]::Decimal
$DT_Date  = [Microsoft.AnalysisServices.Tabular.DataType]::DateTime
$DT_Bool  = [Microsoft.AnalysisServices.Tabular.DataType]::Boolean
$Sum_Sum  = [Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum
$Sum_None = [Microsoft.AnalysisServices.Tabular.AggregateFunction]::None

# --- DimDate ---
$tDate = New-MTable -TableName "DimDate" -SchemaItem "DimDate" -DataCategory "Time" -Description "Dimensión calendario y períodos fiscales de cuotas Adventure Works (2022-2025)." -Columns @(
    @{ Name="DateKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="FullDate"; Type=$DT_Date; Format="yyyy-MM-dd"; IsKey=$true },
    @{ Name="CalendarYear"; Type=$DT_Int; Format="0" },
    @{ Name="CalendarQuarter"; Type=$DT_Int; Format="0" },
    @{ Name="CalendarQuarterLabel"; Type=$DT_Str },
    @{ Name="MonthNumber"; Type=$DT_Int; Format="0"; Hidden=$true },
    @{ Name="MonthNameEs"; Type=$DT_Str },
    @{ Name="YearMonth"; Type=$DT_Str },
    @{ Name="YearMonthSort"; Type=$DT_Int; Hidden=$true },
    @{ Name="FiscalYearCode"; Type=$DT_Str },
    @{ Name="FiscalQuarterNum"; Type=$DT_Int; Format="0" },
    @{ Name="QuotaPeriodSeq"; Type=$DT_Int; Hidden=$true },
    @{ Name="QuotaPeriodLabel"; Type=$DT_Str }
)
$tDate.Columns["MonthNameEs"].SortByColumn = $tDate.Columns["MonthNumber"]
$tDate.Columns["YearMonth"].SortByColumn = $tDate.Columns["YearMonthSort"]
$tDate.Columns["QuotaPeriodLabel"].SortByColumn = $tDate.Columns["QuotaPeriodSeq"]
$model.Tables.Add($tDate)

# --- DimChannel ---
$tChannel = New-MTable -TableName "DimChannel" -SchemaItem "DimChannel" -Description "Canal comercial: Corporativo B2B vs Online B2C." -Columns @(
    @{ Name="ChannelKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="ChannelName"; Type=$DT_Str },
    @{ Name="ChannelDescription"; Type=$DT_Str }
)
$model.Tables.Add($tChannel)

# --- DimTerritory ---
$tTerritory = New-MTable -TableName "DimTerritory" -SchemaItem "DimTerritory" -Description "Territorios y regiones comerciales." -Columns @(
    @{ Name="TerritoryKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="TerritoryName"; Type=$DT_Str },
    @{ Name="CountryRegionCode"; Type=$DT_Str },
    @{ Name="TerritoryGroup"; Type=$DT_Str }
)
$model.Tables.Add($tTerritory)

# --- DimSalesPerson ---
$tSalesPerson = New-MTable -TableName "DimSalesPerson" -SchemaItem "DimSalesPerson" -Description "Ejecutivos de ventas corporativos y miembro especial -1 para canal Online." -Columns @(
    @{ Name="SalesPersonKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="SalesPersonName"; Type=$DT_Str },
    @{ Name="JobTitle"; Type=$DT_Str },
    @{ Name="LoginID"; Type=$DT_Str },
    @{ Name="EmailAddress"; Type=$DT_Str },
    @{ Name="AssignedTerritoryName"; Type=$DT_Str },
    @{ Name="AssignedTerritoryGroup"; Type=$DT_Str },
    @{ Name="IsManager"; Type=$DT_Bool },
    @{ Name="CommissionPct"; Type=$DT_Dec; Format="0.00%" },
    @{ Name="CurrentSalesQuota"; Type=$DT_Dec; Format="\$#,0.00" }
)
$model.Tables.Add($tSalesPerson)

# --- DimSpecialOffer ---
$tOffer = New-MTable -TableName "DimSpecialOffer" -SchemaItem "DimSpecialOffer" -Description "Promociones y descuentos aplicados en detalle de pedido." -Columns @(
    @{ Name="PromotionKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="OfferDescription"; Type=$DT_Str },
    @{ Name="OfferType"; Type=$DT_Str },
    @{ Name="OfferCategory"; Type=$DT_Str },
    @{ Name="DiscountPct"; Type=$DT_Dec; Format="0.0%" },
    @{ Name="IsDiscountApplied"; Type=$DT_Bool }
)
$model.Tables.Add($tOffer)

# --- DimProduct ---
$tProduct = New-MTable -TableName "DimProduct" -SchemaItem "DimProduct" -Description "Catálogo desnormalizado de productos con líneas, categorías, subcategorías y manejo de NULLs." -Columns @(
    @{ Name="ProductKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="ProductNumber"; Type=$DT_Str },
    @{ Name="ProductName"; Type=$DT_Str },
    @{ Name="CategoryName"; Type=$DT_Str },
    @{ Name="SubcategoryName"; Type=$DT_Str },
    @{ Name="ModelName"; Type=$DT_Str },
    @{ Name="ProductLineCode"; Type=$DT_Str },
    @{ Name="ProductLineName"; Type=$DT_Str },
    @{ Name="ClassName"; Type=$DT_Str },
    @{ Name="StyleName"; Type=$DT_Str },
    @{ Name="ColorName"; Type=$DT_Str },
    @{ Name="CurrentListPrice"; Type=$DT_Dec; Format="\$#,0.00" },
    @{ Name="CurrentStandardCost"; Type=$DT_Dec; Format="\$#,0.00" },
    @{ Name="IsManufactured"; Type=$DT_Bool },
    @{ Name="IsDiscontinued"; Type=$DT_Bool }
)
$model.Tables.Add($tProduct)

# --- DimCustomer ---
$tCustomer = New-MTable -TableName "DimCustomer" -SchemaItem "DimCustomer" -Description "Clientes corporativos B2B (tiendas deduplicadas) y consumidores Online B2C." -Columns @(
    @{ Name="CustomerKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="CustomerType"; Type=$DT_Str },
    @{ Name="StoreID"; Type=$DT_Int; Hidden=$true },
    @{ Name="CustomerName"; Type=$DT_Str },
    @{ Name="BusinessTypeCode"; Type=$DT_Str },
    @{ Name="BusinessTypeName"; Type=$DT_Str },
    @{ Name="Specialty"; Type=$DT_Str },
    @{ Name="AnnualSalesDeclared"; Type=$DT_Dec; Format="\$#,0" },
    @{ Name="AnnualRevenueDeclared"; Type=$DT_Dec; Format="\$#,0" },
    @{ Name="NumberEmployees"; Type=$DT_Int; Format="#,0" },
    @{ Name="YearOpened"; Type=$DT_Int; Format="0" },
    @{ Name="AssignedSalesPersonKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="AssignedTerritoryName"; Type=$DT_Str },
    @{ Name="AssignedTerritoryGroup"; Type=$DT_Str }
)
$model.Tables.Add($tCustomer)

# --- FactSales ---
$tFactSales = New-MTable -TableName "FactSales" -SchemaItem "FactSales" -Description "Tabla de hechos al grano SalesOrderDetailID (121,317 líneas) con costo histórico sin duplicidad." -Columns @(
    @{ Name="SalesOrderDetailID"; Type=$DT_Int; Hidden=$true },
    @{ Name="SalesOrderID"; Type=$DT_Int; Hidden=$true },
    @{ Name="OrderDateKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="ProductKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="CustomerKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="SalesPersonKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="TerritoryKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="ChannelKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="PromotionKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="OrderQty"; Type=$DT_Int; Hidden=$true; SummarizeBy=$Sum_Sum },
    @{ Name="UnitPrice"; Type=$DT_Dec; Hidden=$true },
    @{ Name="ListPriceAtSale"; Type=$DT_Dec; Hidden=$true },
    @{ Name="UnitPriceDiscountPct"; Type=$DT_Dec; Hidden=$true },
    @{ Name="UnitStandardCost"; Type=$DT_Dec; Hidden=$true },
    @{ Name="GrossAmount"; Type=$DT_Dec; Hidden=$true; SummarizeBy=$Sum_Sum },
    @{ Name="DiscountAmount"; Type=$DT_Dec; Hidden=$true; SummarizeBy=$Sum_Sum },
    @{ Name="NetSalesAmount"; Type=$DT_Dec; Hidden=$true; SummarizeBy=$Sum_Sum },
    @{ Name="COGSAmount"; Type=$DT_Dec; Hidden=$true; SummarizeBy=$Sum_Sum },
    @{ Name="AllocatedFreight"; Type=$DT_Dec; Hidden=$true; SummarizeBy=$Sum_Sum },
    @{ Name="AllocatedTax"; Type=$DT_Dec; Hidden=$true; SummarizeBy=$Sum_Sum },
    @{ Name="GrossProfit"; Type=$DT_Dec; Hidden=$true; SummarizeBy=$Sum_Sum },
    @{ Name="OperatingProfit"; Type=$DT_Dec; Hidden=$true; SummarizeBy=$Sum_Sum },
    @{ Name="CostSourceFlag"; Type=$DT_Str }
)
$model.Tables.Add($tFactSales)

# --- FactSalesQuota ---
$tFactQuota = New-MTable -TableName "FactSalesQuota" -SchemaItem "FactSalesQuota" -Description "Cuotas trimestrales históricas por ejecutivo de ventas." -Columns @(
    @{ Name="QuotaKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="QuotaDateKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="SalesPersonKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="TerritoryKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="PeriodStartDate"; Type=$DT_Date; Format="yyyy-MM-dd" },
    @{ Name="PeriodEndDate"; Type=$DT_Date; Format="yyyy-MM-dd" },
    @{ Name="SalesQuota"; Type=$DT_Dec; Hidden=$true; SummarizeBy=$Sum_Sum }
)
$model.Tables.Add($tFactQuota)

# --- DimRiesgoSegmento (Tabla desconectada para segmentación dinámica de Churn en DAX) ---
$tRisk = New-Object Microsoft.AnalysisServices.Tabular.Table
$tRisk.Name = "DimRiesgoSegmento"
$tRisk.LineageTag = [guid]::NewGuid().ToString()
$tRisk.Description = "Tabla desconectada de bandas de riesgo de abandono corporativo evaluada dinámicamente mediante transición de contexto DAX."
foreach ($cDef in @(
    @{ Name="RiesgoOrden"; Type=$DT_Int; Hidden=$true },
    @{ Name="SegmentoRiesgo"; Type=$DT_Str },
    @{ Name="AccionRecomendada"; Type=$DT_Str }
)) {
    $col = New-Object Microsoft.AnalysisServices.Tabular.DataColumn
    $col.Name = $cDef.Name
    $col.SourceColumn = $cDef.Name
    $col.DataType = $cDef.Type
    $col.LineageTag = [guid]::NewGuid().ToString()
    $col.SummarizeBy = $Sum_None
    if ($cDef.Hidden) { $col.IsHidden = $true }
    $tRisk.Columns.Add($col)
}
$tRisk.Columns["SegmentoRiesgo"].SortByColumn = $tRisk.Columns["RiesgoOrden"]
$partRisk = New-Object Microsoft.AnalysisServices.Tabular.Partition
$partRisk.Name = "DimRiesgoSegmento"
$partRisk.Mode = [Microsoft.AnalysisServices.Tabular.ModeType]::Import
$mRisk = New-Object Microsoft.AnalysisServices.Tabular.MPartitionSource
$mRisk.Expression = @'
let
    Origen = #table(
        type table [RiesgoOrden = Int64.Type, SegmentoRiesgo = text, AccionRecomendada = text],
        {
            {1, "1. Crítico (>365 días)", "Plan de rescate ejecutivo urgente"},
            {2, "2. Alto (181-365 días)", "Visita comercial y revisión de condiciones"},
            {3, "3. Medio (121-180 días)", "Contacto preventivo de seguimiento"},
            {4, "4. Bajo (Activo <=120 días)", "Fidelización y ajuste de mezcla rentable"},
            {5, "0. Sin Compras (Inactivo)", "Depuración o activación inicial"}
        }
    )
in
    Origen
'@
$partRisk.Source = $mRisk
$tRisk.Partitions.Add($partRisk)
$model.Tables.Add($tRisk)

# --- Tabla dedicada de Medidas (_Medidas) ---
$tMeasures = New-Object Microsoft.AnalysisServices.Tabular.Table
$tMeasures.Name = "_Medidas"
$tMeasures.LineageTag = [guid]::NewGuid().ToString()
$tMeasures.Description = "Medidas analíticas DAX organizadas por dominio de negocio."

$dummyCol = New-Object Microsoft.AnalysisServices.Tabular.DataColumn
$dummyCol.Name = "_"
$dummyCol.SourceColumn = "_"
$dummyCol.DataType = $DT_Int
$dummyCol.IsHidden = $true
$dummyCol.LineageTag = [guid]::NewGuid().ToString()
$dummyCol.SummarizeBy = $Sum_None
$tMeasures.Columns.Add($dummyCol)

$partM = New-Object Microsoft.AnalysisServices.Tabular.Partition
$partM.Name = "_Medidas"
$partM.Mode = [Microsoft.AnalysisServices.Tabular.ModeType]::Import
$mMSrc = New-Object Microsoft.AnalysisServices.Tabular.MPartitionSource
$mMSrc.Expression = @'
let
    Origen = #table(type table [_ = Int64.Type], {{1}})
in
    Origen
'@
$partM.Source = $mMSrc
$tMeasures.Partitions.Add($partM)

function Add-Measure {
    param(
        [string]$Name,
        [string]$Expression,
        [string]$Format,
        [string]$Folder,
        [string]$Description = ""
    )
    $m = New-Object Microsoft.AnalysisServices.Tabular.Measure
    $m.Name = $Name
    $m.Expression = $Expression
    $m.FormatString = $Format
    $m.DisplayFolder = $Folder
    $m.Description = $Description
    $m.LineageTag = [guid]::NewGuid().ToString()
    $tMeasures.Measures.Add($m)
}

# 01. Ingresos y Costos
Add-Measure -Name "Ingresos Brutos" -Format "`$#,0" -Folder "01. Ingresos y Costos" -Expression "SUM(FactSales[GrossAmount])"
Add-Measure -Name "Descuentos Totales" -Format "`$#,0" -Folder "01. Ingresos y Costos" -Expression "SUM(FactSales[DiscountAmount])"
Add-Measure -Name "Tasa Descuento %" -Format "0.00%" -Folder "01. Ingresos y Costos" -Expression @"
VAR _Bruto = [Ingresos Brutos]
VAR _Desc = [Descuentos Totales]
RETURN
    DIVIDE(_Desc, _Bruto, 0)
"@
Add-Measure -Name "Ingresos Netos" -Format "`$#,0" -Folder "01. Ingresos y Costos" -Expression "SUM(FactSales[NetSalesAmount])"
Add-Measure -Name "Costo Estándar (COGS)" -Format "`$#,0" -Folder "01. Ingresos y Costos" -Expression "SUM(FactSales[COGSAmount])"
Add-Measure -Name "Flete Asignado" -Format "`$#,0" -Folder "01. Ingresos y Costos" -Expression "SUM(FactSales[AllocatedFreight])"
Add-Measure -Name "Unidades Vendidas" -Format "#,0" -Folder "01. Ingresos y Costos" -Expression "SUM(FactSales[OrderQty])"
Add-Measure -Name "Pedidos Únicos" -Format "#,0" -Folder "01. Ingresos y Costos" -Expression "DISTINCTCOUNT(FactSales[SalesOrderID])"
Add-Measure -Name "Ingreso Bruto Lista" -Format "`$#,0" -Folder "01. Ingresos y Costos" -Expression "SUMX(FactSales, FactSales[ListPriceAtSale] * FactSales[OrderQty])"
Add-Measure -Name "Brecha Precio Mayorista" -Format "`$#,0" -Folder "01. Ingresos y Costos" -Description "Diferencia entre el ingreso a precio de lista vigente y el precio unitario facturado antes de descuentos promocionales." -Expression @"
VAR _PrecioLista = [Ingreso Bruto Lista]
VAR _IngresoBruto = [Ingresos Brutos]
RETURN
    _PrecioLista - _IngresoBruto
"@

# 02. Rentabilidad y Márgenes
Add-Measure -Name "Utilidad Bruta" -Format "`$#,0" -Folder "02. Rentabilidad y Márgenes" -Expression @"
VAR _Neto = [Ingresos Netos]
VAR _Costo = [Costo Estándar (COGS)]
RETURN
    _Neto - _Costo
"@
Add-Measure -Name "Margen Bruto %" -Format "0.00%" -Folder "02. Rentabilidad y Márgenes" -Expression @"
VAR _Neto = [Ingresos Netos]
VAR _UtilidadBruta = [Utilidad Bruta]
RETURN
    DIVIDE(_UtilidadBruta, _Neto, 0)
"@
Add-Measure -Name "Utilidad Operativa" -Format "`$#,0" -Folder "02. Rentabilidad y Márgenes" -Expression @"
VAR _Neto = [Ingresos Netos]
VAR _Costo = [Costo Estándar (COGS)]
VAR _Flete = [Flete Asignado]
RETURN
    _Neto - _Costo - _Flete
"@
Add-Measure -Name "Margen Operativo %" -Format "0.00%" -Folder "02. Rentabilidad y Márgenes" -Expression @"
VAR _Neto = [Ingresos Netos]
VAR _UtilidadOp = [Utilidad Operativa]
RETURN
    DIVIDE(_UtilidadOp, _Neto, 0)
"@
Add-Measure -Name "Margen Operativo Año Anterior %" -Format "0.00%" -Folder "02. Rentabilidad y Márgenes" -Expression @"
VAR _MargenPrev =
    CALCULATE(
        [Margen Operativo %],
        DATEADD(DimDate[FullDate], -1, YEAR)
    )
RETURN
    _MargenPrev
"@
Add-Measure -Name "Variación Margen YoY (pp)" -Format "+0.0%;-0.0%;0.0%" -Folder "02. Rentabilidad y Márgenes" -Expression @"
VAR _Actual = [Margen Operativo %]
VAR _Anterior = [Margen Operativo Año Anterior %]
RETURN
    IF(
        NOT ISBLANK(_Anterior),
        (_Actual - _Anterior) * 100,
        BLANK()
    )
"@
Add-Measure -Name "Impacto Flete %" -Format "0.00%" -Folder "02. Rentabilidad y Márgenes" -Expression @"
VAR _Neto = [Ingresos Netos]
VAR _Flete = [Flete Asignado]
RETURN
    DIVIDE(_Flete, _Neto, 0)
"@
Add-Measure -Name "Productos en Pérdida" -Format "#,0" -Folder "02. Rentabilidad y Márgenes" -Description "Cuenta productos cuya utilidad operativa neta es negativa usando transición de contexto sobre DimProduct." -Expression @"
VAR _ProductosNegativos =
    FILTER(
        VALUES(DimProduct[ProductKey]),
        VAR _OpProd = CALCULATE([Utilidad Operativa])
        RETURN
            NOT ISBLANK(_OpProd) && _OpProd < 0
    )
RETURN
    COUNTROWS(_ProductosNegativos)
"@
Add-Measure -Name "Pérdida Operativa Productos Críticos" -Format "`$#,0" -Folder "02. Rentabilidad y Márgenes" -Description "Suma la pérdida operativa generada exclusivamente por productos con rentabilidad negativa mediante transición de contexto." -Expression @"
SUMX(
    VALUES(DimProduct[ProductKey]),
    VAR _OpProd = [Utilidad Operativa]
    RETURN
        IF(_OpProd < 0, _OpProd, 0)
)
"@

# 03. Cuotas y Ejecutivos
Add-Measure -Name "Cuota Asignada" -Format "`$#,0" -Folder "03. Cuotas y Ejecutivos" -Expression "SUM(FactSalesQuota[SalesQuota])"
Add-Measure -Name "Ventas B2B Ejecutivo" -Format "`$#,0" -Folder "03. Cuotas y Ejecutivos" -Expression @"
CALCULATE(
    [Ingresos Netos],
    DimChannel[ChannelKey] = 1
)
"@
Add-Measure -Name "Cumplimiento Cuota %" -Format "0.0%" -Folder "03. Cuotas y Ejecutivos" -Expression @"
VAR _VentasB2B = [Ventas B2B Ejecutivo]
VAR _Cuota = [Cuota Asignada]
RETURN
    DIVIDE(_VentasB2B, _Cuota, BLANK())
"@
Add-Measure -Name "Brecha vs Cuota" -Format "+`$#,0;-`$#,0;`$0" -Folder "03. Cuotas y Ejecutivos" -Expression @"
VAR _VentasB2B = [Ventas B2B Ejecutivo]
VAR _Cuota = [Cuota Asignada]
RETURN
    IF(NOT ISBLANK(_Cuota), _VentasB2B - _Cuota, BLANK())
"@
Add-Measure -Name "Ejecutivos Sobre Meta" -Format "#,0" -Folder "03. Cuotas y Ejecutivos" -Description "Cuenta ejecutivos B2B que igualan o superan el 100% de su cuota en el contexto filtrado." -Expression @"
VAR _EjecutivosEnMeta =
    FILTER(
        VALUES(DimSalesPerson[SalesPersonKey]),
        DimSalesPerson[SalesPersonKey] <> -1
            && NOT ISBLANK([Cuota Asignada])
            && [Cumplimiento Cuota %] >= 1
    )
RETURN
    COUNTROWS(_EjecutivosEnMeta)
"@
Add-Measure -Name "Margen Operativo B2B %" -Format "0.00%" -Folder "03. Cuotas y Ejecutivos" -Expression @"
CALCULATE(
    [Margen Operativo %],
    DimChannel[ChannelKey] = 1
)
"@
Add-Measure -Name "Descuento Promedio B2B %" -Format "0.00%" -Folder "03. Cuotas y Ejecutivos" -Expression @"
CALCULATE(
    [Tasa Descuento %],
    DimChannel[ChannelKey] = 1
)
"@

# 04. Riesgo Abandono Corporativo
Add-Measure -Name "Tiendas Corporativas B2B" -Format "#,0" -Folder "04. Riesgo Abandono Corporativo" -Expression @"
VAR _SoloUnRepRLS = COUNTROWS(ALL(DimSalesPerson)) = 1
VAR _Tiendas =
    FILTER(
        VALUES(DimCustomer[CustomerKey]),
        CALCULATE(MAX(DimCustomer[CustomerType])) = "Corporativo B2B"
            && (NOT _SoloUnRepRLS || [Frecuencia Pedidos B2B] > 0)
    )
RETURN
    COUNTROWS(_Tiendas)
"@
Add-Measure -Name "Última Compra Cliente" -Format "yyyy-MM-dd" -Folder "04. Riesgo Abandono Corporativo" -Expression @"
VAR _LastKey =
    CALCULATE(
        MAX(FactSales[OrderDateKey]),
        REMOVEFILTERS(DimDate)
    )
RETURN
    IF(
        NOT ISBLANK(_LastKey),
        LOOKUPVALUE(DimDate[FullDate], DimDate[DateKey], _LastKey),
        BLANK()
    )
"@
Add-Measure -Name "Días Sin Compra" -Format "#,0" -Folder "04. Riesgo Abandono Corporativo" -Expression @"
VAR _MaxGlobalKey =
    CALCULATE(
        MAX(FactSales[OrderDateKey]),
        REMOVEFILTERS()
    )
VAR _FechaCorte = LOOKUPVALUE(DimDate[FullDate], DimDate[DateKey], _MaxGlobalKey)
VAR _UltimaCompra = [Última Compra Cliente]
RETURN
    IF(
        NOT ISBLANK(_UltimaCompra),
        INT(_FechaCorte - _UltimaCompra),
        BLANK()
    )
"@
Add-Measure -Name "Frecuencia Pedidos B2B" -Format "#,0" -Folder "04. Riesgo Abandono Corporativo" -Expression @"
CALCULATE(
    DISTINCTCOUNT(FactSales[SalesOrderID]),
    REMOVEFILTERS(DimDate),
    DimCustomer[CustomerType] = "Corporativo B2B"
)
"@
Add-Measure -Name "Cadencia Promedio Días" -Format "#,0.0" -Folder "04. Riesgo Abandono Corporativo" -Expression @"
VAR _Pedidos = [Frecuencia Pedidos B2B]
VAR _FirstKey = CALCULATE(MIN(FactSales[OrderDateKey]), REMOVEFILTERS(DimDate))
VAR _LastKey = CALCULATE(MAX(FactSales[OrderDateKey]), REMOVEFILTERS(DimDate))
VAR _FirstDate = IF(NOT ISBLANK(_FirstKey), LOOKUPVALUE(DimDate[FullDate], DimDate[DateKey], _FirstKey))
VAR _LastDate = IF(NOT ISBLANK(_LastKey), LOOKUPVALUE(DimDate[FullDate], DimDate[DateKey], _LastKey))
RETURN
    IF(
        _Pedidos >= 2,
        DIVIDE(INT(_LastDate - _FirstDate), _Pedidos - 1, 90),
        IF(_Pedidos = 1, 90, BLANK())
    )
"@
Add-Measure -Name "Ratio Retraso Cadencia" -Format "0.00x" -Folder "04. Riesgo Abandono Corporativo" -Expression @"
VAR _Recency = [Días Sin Compra]
VAR _Cadencia = [Cadencia Promedio Días]
RETURN
    IF(
        NOT ISBLANK(_Recency),
        DIVIDE(_Recency, MAX(_Cadencia, 30), 0),
        BLANK()
    )
"@
Add-Measure -Name "Score Riesgo Abandono (0-100)" -Format "0.0" -Folder "04. Riesgo Abandono Corporativo" -Expression @"
VAR _EsB2B = CALCULATE(MAX(DimCustomer[CustomerType])) = "Corporativo B2B"
VAR _SoloUnRepRLS = COUNTROWS(ALL(DimSalesPerson)) = 1
VAR _Pedidos = [Frecuencia Pedidos B2B]
VAR _Recency = [Días Sin Compra]
VAR _Ratio = [Ratio Retraso Cadencia]
VAR _ScoreRecency = MIN(60, DIVIDE(_Recency, 365, 0) * 60)
VAR _ScoreCadence = MIN(40, DIVIDE(MAX(_Ratio - 1, 0), 3, 0) * 40)
RETURN
    IF(
        NOT _EsB2B || (_SoloUnRepRLS && _Pedidos = 0),
        BLANK(),
        IF(
            _Pedidos = 0,
            100,
            IF(NOT ISBLANK(_Recency), ROUND(_ScoreRecency + _ScoreCadence, 1), BLANK())
        )
    )
"@
Add-Measure -Name "Nivel Riesgo Abandono" -Format "@" -Folder "04. Riesgo Abandono Corporativo" -Expression @"
VAR _EsB2B = CALCULATE(MAX(DimCustomer[CustomerType])) = "Corporativo B2B"
VAR _SoloUnRepRLS = COUNTROWS(ALL(DimSalesPerson)) = 1
VAR _Pedidos = [Frecuencia Pedidos B2B]
VAR _Recency = [Días Sin Compra]
RETURN
    IF(
        NOT HASONEVALUE(DimCustomer[CustomerKey]) || NOT _EsB2B || (_SoloUnRepRLS && _Pedidos = 0),
        BLANK(),
        SWITCH(
            TRUE(),
            _Pedidos = 0, "0. Sin Compras (Inactivo)",
            _Recency > 365, "1. Crítico (>365 días)",
            _Recency > 180, "2. Alto (181-365 días)",
            _Recency > 120, "3. Medio (121-180 días)",
            "4. Bajo (Activo <=120 días)"
        )
    )
"@
Add-Measure -Name "Tiendas en Riesgo Alto o Crítico" -Format "#,0" -Folder "04. Riesgo Abandono Corporativo" -Description "Cuenta cuentas B2B activas históricamente que superan 180 días sin comprar mediante transición de contexto." -Expression @"
VAR _EnRiesgo =
    FILTER(
        VALUES(DimCustomer[CustomerKey]),
        CALCULATE(MAX(DimCustomer[CustomerType])) = "Corporativo B2B"
            && [Frecuencia Pedidos B2B] > 0
            && [Días Sin Compra] > 180
    )
RETURN
    COUNTROWS(_EnRiesgo)
"@
Add-Measure -Name "Ingresos Históricos en Riesgo" -Format "`$#,0" -Folder "04. Riesgo Abandono Corporativo" -Expression @"
SUMX(
    FILTER(
        VALUES(DimCustomer[CustomerKey]),
        CALCULATE(MAX(DimCustomer[CustomerType])) = "Corporativo B2B"
            && [Frecuencia Pedidos B2B] > 0
            && [Días Sin Compra] > 180
    ),
    CALCULATE([Ingresos Netos], REMOVEFILTERS(DimDate))
)
"@
Add-Measure -Name "Proyección Ingreso Anual en Riesgo" -Format "`$#,0" -Folder "04. Riesgo Abandono Corporativo" -Expression @"
SUMX(
    FILTER(
        VALUES(DimCustomer[CustomerKey]),
        CALCULATE(MAX(DimCustomer[CustomerType])) = "Corporativo B2B"
            && [Frecuencia Pedidos B2B] > 0
            && [Días Sin Compra] > 180
    ),
    VAR _Hist = CALCULATE([Ingresos Netos], REMOVEFILTERS(DimDate))
    VAR _Score = [Score Riesgo Abandono (0-100)]
    RETURN
        (_Hist / 3.0) * DIVIDE(_Score, 100, 0)
)
"@
Add-Measure -Name "Tiendas por Segmento Riesgo" -Format "#,0" -Folder "04. Riesgo Abandono Corporativo" -Description "Métrica dinámica compatible con DimRiesgoSegmento y RLS." -Expression @"
VAR _Seg = SELECTEDVALUE(DimRiesgoSegmento[SegmentoRiesgo])
VAR _SoloUnRepRLS = COUNTROWS(ALL(DimSalesPerson)) = 1
VAR _Tiendas =
    FILTER(
        VALUES(DimCustomer[CustomerKey]),
        CALCULATE(MAX(DimCustomer[CustomerType])) = "Corporativo B2B"
            && (NOT _SoloUnRepRLS || [Frecuencia Pedidos B2B] > 0)
            && (ISBLANK(_Seg) || [Nivel Riesgo Abandono] = _Seg)
    )
RETURN
    COUNTROWS(_Tiendas)
"@
Add-Measure -Name "Ingresos Históricos por Segmento" -Format "`$#,0" -Folder "04. Riesgo Abandono Corporativo" -Description "Suma de ingresos históricos por banda de riesgo dinámica mediante transición de contexto." -Expression @"
VAR _Seg = SELECTEDVALUE(DimRiesgoSegmento[SegmentoRiesgo])
VAR _SoloUnRepRLS = COUNTROWS(ALL(DimSalesPerson)) = 1
RETURN
    SUMX(
        FILTER(
            VALUES(DimCustomer[CustomerKey]),
            CALCULATE(MAX(DimCustomer[CustomerType])) = "Corporativo B2B"
                && (NOT _SoloUnRepRLS || [Frecuencia Pedidos B2B] > 0)
                && (ISBLANK(_Seg) || [Nivel Riesgo Abandono] = _Seg)
        ),
        CALCULATE([Ingresos Netos], REMOVEFILTERS(DimDate))
    )
"@

$model.Tables.Add($tMeasures)

# ==============================================================================
# 3. Relaciones Estrella 1:N Unidireccionales
# ==============================================================================
function Add-StarRelationship {
    param(
        [Microsoft.AnalysisServices.Tabular.Table]$FromTable,
        [string]$FromCol,
        [Microsoft.AnalysisServices.Tabular.Table]$ToTable,
        [string]$ToCol
    )
    $rel = New-Object Microsoft.AnalysisServices.Tabular.SingleColumnRelationship
    $rel.Name = [guid]::NewGuid().ToString()
    $rel.FromColumn = $FromTable.Columns[$FromCol]
    $rel.ToColumn = $ToTable.Columns[$ToCol]
    $rel.FromCardinality = [Microsoft.AnalysisServices.Tabular.RelationshipEndCardinality]::Many
    $rel.ToCardinality = [Microsoft.AnalysisServices.Tabular.RelationshipEndCardinality]::One
    $rel.CrossFilteringBehavior = [Microsoft.AnalysisServices.Tabular.CrossFilteringBehavior]::OneDirection
    $rel.IsActive = $true
    $model.Relationships.Add($rel)
}

Add-StarRelationship $tFactSales "OrderDateKey"   $tDate        "DateKey"
Add-StarRelationship $tFactSales "ProductKey"     $tProduct     "ProductKey"
Add-StarRelationship $tFactSales "CustomerKey"    $tCustomer    "CustomerKey"
Add-StarRelationship $tFactSales "SalesPersonKey" $tSalesPerson "SalesPersonKey"
Add-StarRelationship $tFactSales "TerritoryKey"   $tTerritory   "TerritoryKey"
Add-StarRelationship $tFactSales "ChannelKey"     $tChannel     "ChannelKey"
Add-StarRelationship $tFactSales "PromotionKey"   $tOffer       "PromotionKey"

Add-StarRelationship $tFactQuota "QuotaDateKey"   $tDate        "DateKey"
Add-StarRelationship $tFactQuota "SalesPersonKey" $tSalesPerson "SalesPersonKey"
Add-StarRelationship $tFactQuota "TerritoryKey"   $tTerritory   "TerritoryKey"

# ==============================================================================
# 4. Roles de Seguridad a Nivel de Fila (RLS)
# ==============================================================================
function Add-RLSRole {
    param(
        [string]$RoleName,
        [string]$Description,
        [hashtable]$TableFilters
    )
    $role = New-Object Microsoft.AnalysisServices.Tabular.ModelRole
    $role.Name = $RoleName
    $role.Description = $Description
    $role.ModelPermission = [Microsoft.AnalysisServices.Tabular.ModelPermission]::Read
    foreach ($tblName in $TableFilters.Keys) {
        $tp = New-Object Microsoft.AnalysisServices.Tabular.TablePermission
        $tp.Table = $model.Tables[$tblName]
        $tp.FilterExpression = $TableFilters[$tblName]
        $role.TablePermissions.Add($tp)
    }
    $model.Roles.Add($role)
}

Add-RLSRole -RoleName "Junta_Directiva" -Description "Acceso ejecutivo completo sin restricciones a todos los canales, regiones y ejecutivos." -TableFilters @{}

Add-RLSRole -RoleName "Ejecutivo_Dinamico" -Description "RLS dinámico por usuario autenticado (EmailAddress o LoginID via USERPRINCIPALNAME)." -TableFilters @{
    "DimSalesPerson" = 'LOWER(DimSalesPerson[EmailAddress]) = LOWER(USERPRINCIPALNAME()) || LOWER(DimSalesPerson[LoginID]) = LOWER(USERPRINCIPALNAME())'
}

Add-RLSRole -RoleName "Region_NorthAmerica" -Description "Visibilidad restringida únicamente a la región North America." -TableFilters @{
    "DimTerritory" = 'DimTerritory[TerritoryGroup] = "North America"'
    "DimCustomer"  = 'DimCustomer[AssignedTerritoryGroup] = "North America"'
}

Add-RLSRole -RoleName "Region_Europe" -Description "Visibilidad restringida únicamente a la región Europe." -TableFilters @{
    "DimTerritory" = 'DimTerritory[TerritoryGroup] = "Europe"'
    "DimCustomer"  = 'DimCustomer[AssignedTerritoryGroup] = "Europe"'
}

Add-RLSRole -RoleName "Region_Pacific" -Description "Visibilidad restringida únicamente a la región Pacific." -TableFilters @{
    "DimTerritory" = 'DimTerritory[TerritoryGroup] = "Pacific"'
    "DimCustomer"  = 'DimCustomer[AssignedTerritoryGroup] = "Pacific"'
}

# Serializar modelo oficial a TMDL en AdventureWorks_Rentabilidad.SemanticModel\definition
[Microsoft.AnalysisServices.Tabular.TmdlSerializer]::SerializeDatabaseToFolder($db, $smDefDir)
Write-Output "TMDL del SemanticModel serializado correctamente en $smDefDir"

# ==============================================================================
# 5. Construcción del Reporte PBIR (4 Páginas de Storytelling sin sobrecarga)
# ==============================================================================
$verJson = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/versionMetadata/1.0.0/schema.json",
  "version": "2.0.0"
}
'@
[System.IO.File]::WriteAllText((Join-Path $repDefDir "version.json"), $verJson, $utf8NoBom)

$reportJson = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/report/3.3.0/schema.json",
  "themeCollection": {
    "baseTheme": {
      "name": "Fluent2-CY26SU10",
      "reportVersionAtImport": {
        "visual": "2.14.0",
        "report": "3.4.0",
        "page": "2.3.1"
      },
      "type": "SharedResources"
    }
  },
  "objects": {
    "section": [
      {
        "properties": {
          "verticalAlignment": {
            "expr": {
              "Literal": {
                "Value": "'Top'"
              }
            }
          }
        }
      }
    ],
    "outspacePane": [
      {
        "properties": {
          "expanded": {
            "expr": {
              "Literal": {
                "Value": "false"
              }
            }
          }
        }
      }
    ]
  },
  "resourcePackages": [
    {
      "name": "SharedResources",
      "type": "SharedResources",
      "items": [
        {
          "name": "Fluent2-CY26SU10",
          "path": "BaseThemes/Fluent2-CY26SU10.json",
          "type": "BaseTheme"
        }
      ]
    }
  ],
  "settings": {
    "useStylableVisualContainerHeader": true,
    "exportDataMode": "AllowSummarized",
    "defaultDrillFilterOtherVisuals": true,
    "allowChangeFilterTypes": true,
    "useEnhancedTooltips": true,
    "useDefaultAggregateDisplayName": true
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $repDefDir "report.json"), $reportJson, $utf8NoBom)

# Helpers PBIR para proyecciones y visuales
function New-ColField($entity, $prop) {
    return @{
        field = @{
            Column = @{
                Expression = @{ SourceRef = @{ Entity = $entity } }
                Property = $prop
            }
        }
        queryRef = "$entity.$prop"
        nativeQueryRef = $prop
    }
}

function New-MeasureField($entity, $prop) {
    return @{
        field = @{
            Measure = @{
                Expression = @{ SourceRef = @{ Entity = $entity } }
                Property = $prop
            }
        }
        queryRef = "$entity.$prop"
        nativeQueryRef = $prop
    }
}

function New-TitleContainerObj($title, $subtitle = "") {
    $obj = @{
        title = @(
            @{
                properties = @{
                    show = @{ expr = @{ Literal = @{ Value = "true" } } }
                    text = @{ expr = @{ Literal = @{ Value = "'$($title -replace "'","''")'" } } }
                }
            }
        )
    }
    if ($subtitle) {
        $obj.subTitle = @(
            @{
                properties = @{
                    show = @{ expr = @{ Literal = @{ Value = "true" } } }
                    text = @{ expr = @{ Literal = @{ Value = "'$($subtitle -replace "'","''")'" } } }
                }
            }
        )
    }
    return $obj
}

function New-VisualBase($name, $x, $y, $w, $h, $z, $visualObj) {
    return @{
        '$schema' = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/visualContainer/2.14.0/schema.json"
        name = $name
        position = @{
            x = [double]$x
            y = [double]$y
            z = [int]$z
            height = [double]$h
            width = [double]$w
            tabOrder = [int]$z
        }
        visual = $visualObj
    }
}

function New-HeaderTextbox($name, $title, $subtitle, $x=24, $y=16, $w=980, $h=76, $z=0) {
    $v = @{
        visualType = "textbox"
        objects = @{
            general = @(
                @{
                    properties = @{
                        paragraphs = @(
                            @{
                                textRuns = @(
                                    @{
                                        value = $title
                                        textStyle = @{
                                            fontFamily = "Segoe UI Semibold"
                                            fontSize = "18pt"
                                            color = "#0F2942"
                                        }
                                    }
                                )
                            },
                            @{
                                textRuns = @(
                                    @{
                                        value = $subtitle
                                        textStyle = @{
                                            fontFamily = "Segoe UI"
                                            fontSize = "10.5pt"
                                            color = "#475569"
                                        }
                                    }
                                )
                            }
                        )
                    }
                }
            )
        }
        drillFilterOtherVisuals = $false
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

function New-Slicer($name, $entity, $prop, $label, $x, $y=16, $w=280, $h=76, $z=100) {
    $proj = New-ColField $entity $prop
    $proj.active = $true
    $v = @{
        visualType = "slicer"
        query = @{
            queryState = @{
                Values = @{
                    projections = @($proj)
                }
            }
        }
        objects = @{
            data = @(
                @{
                    properties = @{
                        mode = @{ expr = @{ Literal = @{ Value = "'Dropdown'" } } }
                    }
                }
            )
            header = @(
                @{
                    properties = @{
                        show = @{ expr = @{ Literal = @{ Value = "true" } } }
                        text = @{ expr = @{ Literal = @{ Value = "'$label'" } } }
                    }
                }
            )
            selection = @(
                @{
                    properties = @{
                        singleSelect = @{ expr = @{ Literal = @{ Value = "false" } } }
                    }
                }
            )
        }
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

function New-KpiCard($name, $measureName, $title, $x, $y=108, $w=456, $h=116, $z=200, $accentHex="#0F2942") {
    $v = @{
        visualType = "card"
        query = @{
            queryState = @{
                Values = @{
                    projections = @( (New-MeasureField "_Medidas" $measureName) )
                }
            }
        }
        objects = @{
            labels = @(
                @{
                    properties = @{
                        color = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'$accentHex'" } } } } }
                        fontSize = @{ expr = @{ Literal = @{ Value = "26D" } } }
                    }
                }
            )
            categoryLabels = @(
                @{
                    properties = @{
                        show = @{ expr = @{ Literal = @{ Value = "true" } } }
                        fontSize = @{ expr = @{ Literal = @{ Value = "11D" } } }
                    }
                }
            )
        }
        visualContainerObjects = (New-TitleContainerObj $title)
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

function New-ComboChart($name, $title, $subtitle, $catEntity, $catProp, $colMeasures, $lineMeasures, $x, $y, $w, $h, $z=300) {
    $catProj = New-ColField $catEntity $catProp
    $catProj.active = $true
    $yProjs = @()
    foreach ($m in $colMeasures) { $yProjs += (New-MeasureField "_Medidas" $m) }
    $y2Projs = @()
    foreach ($m in $lineMeasures) { $y2Projs += (New-MeasureField "_Medidas" $m) }

    $v = @{
        visualType = "lineClusteredColumnComboChart"
        query = @{
            queryState = @{
                Category = @{ projections = @($catProj) }
                Y = @{ projections = $yProjs }
                Y2 = @{ projections = $y2Projs }
            }
            sortDefinition = @{
                sort = @(
                    @{
                        field = @{ Column = @{ Expression = @{ SourceRef = @{ Entity = $catEntity } }; Property = $catProp } }
                        direction = "Ascending"
                    }
                )
            }
        }
        visualContainerObjects = (New-TitleContainerObj $title $subtitle)
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

function New-BarOrColChart($name, $visualType, $title, $subtitle, $catEntity, $catProp, $seriesEntity, $seriesProp, $measures, $x, $y, $w, $h, $z=310, $sortByMeasure=$true) {
    $catProj = New-ColField $catEntity $catProp
    $catProj.active = $true
    $yProjs = @()
    foreach ($m in $measures) { $yProjs += (New-MeasureField "_Medidas" $m) }

    $qs = @{
        Category = @{ projections = @($catProj) }
        Y = @{ projections = $yProjs }
    }
    if ($seriesEntity -and $seriesProp) {
        $serProj = New-ColField $seriesEntity $seriesProp
        $serProj.active = $true
        $qs.Series = @{ projections = @($serProj) }
    }

    $sortField = if ($sortByMeasure) {
        @{ Measure = @{ Expression = @{ SourceRef = @{ Entity = "_Medidas" } }; Property = $measures[0] } }
    } else {
        @{ Column = @{ Expression = @{ SourceRef = @{ Entity = $catEntity } }; Property = $catProp } }
    }
    $sortDir = if ($sortByMeasure) { "Descending" } else { "Ascending" }

    $v = @{
        visualType = $visualType
        query = @{
            queryState = $qs
            sortDefinition = @{
                sort = @( @{ field = $sortField; direction = $sortDir } )
            }
        }
        visualContainerObjects = (New-TitleContainerObj $title $subtitle)
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

function New-ScatterChart($name, $title, $subtitle, $catEntity, $catProp, $serEntity, $serProp, $xMeasure, $yMeasure, $sizeMeasure, $x, $y, $w, $h, $z=320) {
    $catProj = New-ColField $catEntity $catProp
    $catProj.active = $true
    $serProj = New-ColField $serEntity $serProp
    $serProj.active = $true

    $v = @{
        visualType = "scatterChart"
        query = @{
            queryState = @{
                Category = @{ projections = @($catProj) }
                Series = @{ projections = @($serProj) }
                X = @{ projections = @( (New-MeasureField "_Medidas" $xMeasure) ) }
                Y = @{ projections = @( (New-MeasureField "_Medidas" $yMeasure) ) }
                Size = @{ projections = @( (New-MeasureField "_Medidas" $sizeMeasure) ) }
            }
        }
        visualContainerObjects = (New-TitleContainerObj $title $subtitle)
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

function New-TableVisual($name, $title, $subtitle, $cols, $measures, $sortMeasure, $x, $y, $w, $h, $z=330) {
    $projs = @()
    foreach ($c in $cols) {
        $p = New-ColField $c.Entity $c.Prop
        $p.active = $true
        $projs += $p
    }
    foreach ($m in $measures) {
        $projs += (New-MeasureField "_Medidas" $m)
    }

    $q = @{
        queryState = @{
            Values = @{ projections = $projs }
        }
    }
    if ($sortMeasure) {
        $q.sortDefinition = @{
            sort = @(
                @{
                    field = @{ Measure = @{ Expression = @{ SourceRef = @{ Entity = "_Medidas" } }; Property = $sortMeasure } }
                    direction = "Descending"
                }
            )
        }
    }

    $v = @{
        visualType = "tableEx"
        query = $q
        visualContainerObjects = (New-TitleContainerObj $title $subtitle)
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

function Write-ReportPage($pageId, $displayName, $visuals, $pageFilters = $null) {
    $pageDir = Join-Path $repDefDir "pages\$pageId"
    New-Item -ItemType Directory -Path $pageDir -Force | Out-Null

    $pageObj = @{
        '$schema' = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/page/2.1.0/schema.json"
        name = $pageId
        displayName = $displayName
        displayOption = "FitToPage"
        height = 1080
        width = 1920
        objects = @{
            background = @(
                @{
                    properties = @{
                        color = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#F4F6F9'" } } } } }
                        transparency = @{ expr = @{ Literal = @{ Value = "0D" } } }
                    }
                }
            )
        }
    }
    if ($pageFilters) {
        $pageObj.filterConfig = @{ filters = $pageFilters }
    }
    [System.IO.File]::WriteAllText((Join-Path $pageDir "page.json"), ($pageObj | ConvertTo-Json -Depth 25), $utf8NoBom)

    foreach ($vis in $visuals) {
        $vDir = Join-Path $pageDir "visuals\$($vis.name)"
        New-Item -ItemType Directory -Path $vDir -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $vDir "visual.json"), ($vis | ConvertTo-Json -Depth 25), $utf8NoBom)
    }
}

# IDs estables para las 4 páginas
$p1 = "10000000000000000001"
$p2 = "10000000000000000002"
$p3 = "10000000000000000003"
$p4 = "10000000000000000004"

$pagesMeta = @{
    '$schema' = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/pagesMetadata/1.1.0/schema.json"
    pageOrder = @($p1, $p2, $p3, $p4)
    activePageName = $p1
}
New-Item -ItemType Directory -Path (Join-Path $repDefDir "pages") -Force | Out-Null
[System.IO.File]::WriteAllText((Join-Path $repDefDir "pages\pages.json"), ($pagesMeta | ConvertTo-Json -Depth 10), $utf8NoBom)

# --- PÁGINA 1: Diagnóstico del Margen (Storytelling Ejecutivo) ---
Write-ReportPage $p1 "1. Diagnóstico del Margen" @(
    (New-HeaderTextbox "p1_hdr" "Adventure Works Cycles — Diagnóstico de Caída del Margen Operativo" "Los ingresos crecieron +200% (2022–2024), pero el margen cayó por el canal B2B de Bicicletas (alza de costos +16.8%, descuentos y flete)."),
    (New-Slicer "p1_s1" "DimDate" "CalendarYear" "Año Calendario" 1024 16 280 76 101),
    (New-Slicer "p1_s2" "DimChannel" "ChannelName" "Canal Comercial" 1320 16 280 76 102),
    (New-Slicer "p1_s3" "DimTerritory" "TerritoryGroup" "Región" 1616 16 280 76 103),

    (New-KpiCard "p1_k1" "Ingresos Brutos" "Ingresos Brutos" 24 108 456 116 201 "#0F2942"),
    (New-KpiCard "p1_k2" "Ingresos Netos" "Ingresos Netos" 496 108 456 116 202 "#118DFF"),
    (New-KpiCard "p1_k3" "Margen Bruto %" "Margen Bruto %" 968 108 456 116 203 "#0D9488"),
    (New-KpiCard "p1_k4" "Margen Operativo %" "Margen Operativo %" 1440 108 456 116 204 "#DC2626"),

    (New-ComboChart "p1_v1" "Evolución Mensual: Ingresos Netos vs Margen Operativo %" "Caída sostenida de rentabilidad entre 2023 y 2024 pese al crecimiento de ventas" "DimDate" "YearMonth" @("Ingresos Netos") @("Margen Operativo %") 24 240 928 396 301),
    (New-BarOrColChart "p1_v2" "clusteredBarChart" "Margen Operativo % por Categoría y Canal" "Bicicletas B2B opera en pérdida (-4.9%) frente a Bicicletas Online (+38.1%)" "DimProduct" "CategoryName" "DimChannel" "ChannelName" @("Margen Operativo %") 968 240 928 396 302 $true),
    (New-BarOrColChart "p1_v3" "clusteredColumnChart" "Componentes de Erosión vs Utilidad Operativa por Año" "Incremento de descuentos (hasta `$299K) y fletes (`$1.27M) en 2024" "DimDate" "CalendarYear" $null $null @("Utilidad Operativa", "Flete Asignado", "Descuentos Totales") 24 652 928 404 303 $false),
    (New-TableVisual "p1_v4" "Estado de Resultados por Categoría y Canal" "Auditoría de ingresos, costos históricos reales (ProductCostHistory) y utilidad operativa" @(
        @{Entity="DimProduct";Prop="CategoryName"},
        @{Entity="DimChannel";Prop="ChannelName"}
    ) @("Ingresos Brutos","Descuentos Totales","Ingresos Netos","Costo Estándar (COGS)","Flete Asignado","Utilidad Operativa","Margen Operativo %") "Ingresos Netos" 968 652 928 404 304)
)

# --- PÁGINA 2: Rentabilidad Real por Línea de Producto ---
Write-ReportPage $p2 "2. Rentabilidad por Línea" @(
    (New-HeaderTextbox "p2_hdr" "Auditoría de Rentabilidad Real por Línea de Producto y Subcategoría" "Evaluación con costos históricos exactos de ProductCostHistory y brecha frente a precios de lista."),
    (New-Slicer "p2_s1" "DimDate" "CalendarYear" "Año Calendario" 1024 16 280 76 101),
    (New-Slicer "p2_s2" "DimProduct" "CategoryName" "Categoría" 1320 16 280 76 102),
    (New-Slicer "p2_s3" "DimChannel" "ChannelName" "Canal Comercial" 1616 16 280 76 103),

    (New-KpiCard "p2_k1" "Utilidad Operativa" "Utilidad Operativa Total" 24 108 456 116 201 "#0F2942"),
    (New-KpiCard "p2_k2" "Tasa Descuento %" "Tasa Descuento %" 496 108 456 116 202 "#D97706"),
    (New-KpiCard "p2_k3" "Productos en Pérdida" "Productos en Pérdida (SKU)" 968 108 456 116 203 "#DC2626"),
    (New-KpiCard "p2_k4" "Pérdida Operativa Productos Críticos" "Pérdida en SKUs Negativos" 1440 108 456 116 204 "#DC2626"),

    (New-BarOrColChart "p2_v1" "clusteredBarChart" "Utilidad Operativa por Línea de Producto y Categoría" "Impacto de líneas Ruta (Road) y Montaña (Mountain) en el resultado operativo" "DimProduct" "ProductLineName" "DimProduct" "CategoryName" @("Utilidad Operativa") 24 240 760 400 301 $true),
    (New-ScatterChart "p2_v2" "Matriz Volumen vs Margen Operativo % por Subcategoría" "Tamaño de burbuja = Unidades Vendidas; identifica subcategorías de alto ingreso y margen negativo" "DimProduct" "SubcategoryName" "DimProduct" "CategoryName" "Ingresos Netos" "Margen Operativo %" "Unidades Vendidas" 800 240 1096 400 302),
    (New-TableVisual "p2_v3" "Auditoría de Rentabilidad por Categoría, Línea y Subcategoría" "Detalle completo con Brecha de Precio Mayorista, Descuentos, COGS histórico y Flete" @(
        @{Entity="DimProduct";Prop="CategoryName"},
        @{Entity="DimProduct";Prop="ProductLineName"},
        @{Entity="DimProduct";Prop="SubcategoryName"}
    ) @("Ingresos Brutos","Brecha Precio Mayorista","Descuentos Totales","Ingresos Netos","Costo Estándar (COGS)","Flete Asignado","Utilidad Operativa","Margen Operativo %") "Ingresos Netos" 24 656 1872 400 303)
)

# --- PÁGINA 3: Cumplimiento de Cuotas de Ejecutivos ---
$p3FilterValRow = New-Object System.Collections.ArrayList
[void]$p3FilterValRow.Add(@{ Literal = @{ Value = "'Canal Online / Sin Ejecutivo'" } })
$p3FilterValues = New-Object System.Collections.ArrayList
[void]$p3FilterValues.Add($p3FilterValRow)

$p3Filters = @(
    @{
        name = "f_p3_exec_only"
        field = @{ Column = @{ Expression = @{ SourceRef = @{ Entity = "DimSalesPerson" } }; Property = "SalesPersonName" } }
        type = "Categorical"
        filter = @{
            Version = 2
            From = @( @{ Name = "s"; Entity = "DimSalesPerson"; Type = 0 } )
            Where = @(
                @{
                    Condition = @{
                        Not = @{
                            Expression = @{
                                In = @{
                                    Expressions = @( @{ Column = @{ Expression = @{ SourceRef = @{ Source = "s" } }; Property = "SalesPersonName" } } )
                                    Values = $p3FilterValues
                                }
                            }
                        }
                    }
                }
            )
        }
    }
)
Write-ReportPage $p3 "3. Cuotas Ejecutivos" @(
    (New-HeaderTextbox "p3_hdr" "Evaluación de Cumplimiento de Cuotas y Disciplina de Márgenes (B2B)" "Comparación de ventas netas B2B vs cuotas trimestrales históricas por ejecutivo y territorio."),
    (New-Slicer "p3_s1" "DimDate" "FiscalYearCode" "Año Fiscal Cuotas" 1024 16 280 76 101),
    (New-Slicer "p3_s2" "DimTerritory" "TerritoryGroup" "Región" 1320 16 280 76 102),
    (New-Slicer "p3_s3" "DimSalesPerson" "SalesPersonName" "Ejecutivo" 1616 16 280 76 103),

    (New-KpiCard "p3_k1" "Ventas B2B Ejecutivo" "Ventas B2B Ejecutivos" 24 108 456 116 201 "#118DFF"),
    (New-KpiCard "p3_k2" "Cuota Asignada" "Cuota Asignada" 496 108 456 116 202 "#475569"),
    (New-KpiCard "p3_k3" "Cumplimiento Cuota %" "Cumplimiento Cuota %" 968 108 456 116 203 "#D97706"),
    (New-KpiCard "p3_k4" "Ejecutivos Sobre Meta" "Ejecutivos >= 100% Meta" 1440 108 456 116 204 "#0D9488"),

    (New-BarOrColChart "p3_v1" "clusteredBarChart" "Ventas B2B vs Cuota Asignada por Ejecutivo" "Desempeño individual frente a cuota asignada en el período seleccionado" "DimSalesPerson" "SalesPersonName" $null $null @("Ventas B2B Ejecutivo","Cuota Asignada") 24 240 880 410 301 $true),
    (New-ComboChart "p3_v2" "Evolución Trimestral: Ventas B2B vs Cuota y Cumplimiento %" "Los 12 ciclos trimestrales de cuota muestran cumplimiento entre 79.6% y 89.1%" "DimDate" "QuotaPeriodLabel" @("Ventas B2B Ejecutivo","Cuota Asignada") @("Cumplimiento Cuota %") 920 240 976 410 302),
    (New-TableVisual "p3_v3" "Scorecard Ejecutivo: Cuota, Descuentos y Margen Operativo B2B" "Cruza cumplimiento comercial con disciplina de descuento y margen real generado" @(
        @{Entity="DimSalesPerson";Prop="SalesPersonName"},
        @{Entity="DimSalesPerson";Prop="AssignedTerritoryName"},
        @{Entity="DimSalesPerson";Prop="AssignedTerritoryGroup"}
    ) @("Ventas B2B Ejecutivo","Cuota Asignada","Cumplimiento Cuota %","Brecha vs Cuota","Descuento Promedio B2B %","Margen Operativo B2B %") "Ventas B2B Ejecutivo" 24 666 1872 390 303)
) $p3Filters

# --- PÁGINA 4: Proyección de Riesgo de Abandono de Clientes Corporativos ---
$p4FilterValRow = New-Object System.Collections.ArrayList
[void]$p4FilterValRow.Add(@{ Literal = @{ Value = "'Corporativo B2B'" } })
$p4FilterValues = New-Object System.Collections.ArrayList
[void]$p4FilterValues.Add($p4FilterValRow)

$p4Filters = @(
    @{
        name = "f_p4_b2b_only"
        field = @{ Column = @{ Expression = @{ SourceRef = @{ Entity = "DimCustomer" } }; Property = "CustomerType" } }
        type = "Categorical"
        filter = @{
            Version = 2
            From = @( @{ Name = "c"; Entity = "DimCustomer"; Type = 0 } )
            Where = @(
                @{
                    Condition = @{
                        In = @{
                            Expressions = @( @{ Column = @{ Expression = @{ SourceRef = @{ Source = "c" } }; Property = "CustomerType" } } )
                            Values = $p4FilterValues
                        }
                    }
                }
            )
        }
    }
)
Write-ReportPage $p4 "4. Riesgo Abandono B2B" @(
    (New-HeaderTextbox "p4_hdr" "Proyección de Riesgo de Abandono de Clientes Corporativos (B2B)" "Modelo dinámico de recencia y cadencia histórica (RFM) para priorizar retención de cuentas en riesgo."),
    (New-Slicer "p4_s1" "DimCustomer" "AssignedTerritoryGroup" "Región Cuenta" 1024 16 280 76 101),
    (New-Slicer "p4_s2" "DimCustomer" "Specialty" "Especialidad Tienda" 1320 16 280 76 102),
    (New-Slicer "p4_s3" "DimCustomer" "BusinessTypeName" "Tipo de Negocio" 1616 16 280 76 103),

    (New-KpiCard "p4_k1" "Tiendas Corporativas B2B" "Tiendas Corporativas B2B" 24 108 456 116 201 "#0F2942"),
    (New-KpiCard "p4_k2" "Tiendas en Riesgo Alto o Crítico" "Tiendas Riesgo Alto/Crítico" 496 108 456 116 202 "#DC2626"),
    (New-KpiCard "p4_k3" "Ingresos Históricos en Riesgo" "Ingresos Históricos en Riesgo" 968 108 456 116 203 "#D97706"),
    (New-KpiCard "p4_k4" "Proyección Ingreso Anual en Riesgo" "Proyección Anual en Riesgo" 1440 108 456 116 204 "#DC2626"),

    (New-BarOrColChart "p4_v1" "clusteredBarChart" "Distribución de Tiendas B2B por Nivel de Riesgo" "Calculado dinámicamente mediante transición de contexto sobre la cartera activa" "DimRiesgoSegmento" "SegmentoRiesgo" $null $null @("Tiendas por Segmento Riesgo") 24 240 928 380 301 $false),
    (New-BarOrColChart "p4_v2" "clusteredBarChart" "Ingresos Históricos en Riesgo por Banda y Región" "Exposición financiera de cuentas con >180 días sin pedidos según región" "DimRiesgoSegmento" "SegmentoRiesgo" "DimCustomer" "AssignedTerritoryGroup" @("Ingresos Históricos por Segmento") 968 240 928 380 302 $false),
    (New-TableVisual "p4_v3" "Cuentas Corporativas Priorizadas para Plan de Retención" "Detalle por tienda: frecuencia, última compra, días de atraso vs cadencia, score y rentabilidad" @(
        @{Entity="DimCustomer";Prop="CustomerName"},
        @{Entity="DimCustomer";Prop="BusinessTypeName"},
        @{Entity="DimCustomer";Prop="Specialty"},
        @{Entity="DimCustomer";Prop="AssignedTerritoryName"}
    ) @("Frecuencia Pedidos B2B","Última Compra Cliente","Días Sin Compra","Cadencia Promedio Días","Score Riesgo Abandono (0-100)","Nivel Riesgo Abandono","Ingresos Netos","Margen Operativo %") "Score Riesgo Abandono (0-100)" 24 636 1872 420 303)
) $p4Filters

Write-Output "Proyecto Power BI (.pbip) generado exitosamente en $rootDir"
