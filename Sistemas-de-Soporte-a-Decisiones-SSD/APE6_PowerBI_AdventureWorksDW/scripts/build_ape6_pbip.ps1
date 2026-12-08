$ErrorActionPreference = "Stop"

# Cargar ensamblados TOM desde SQL Server 170
Add-Type -Path "C:\Program Files\Microsoft SQL Server\170\DTS\Binn\Microsoft.AnalysisServices.Core.dll"
Add-Type -Path "C:\Program Files\Microsoft SQL Server\170\DTS\Binn\Microsoft.AnalysisServices.Tabular.dll"

$rootDir = "c:\Users\Matius\Desktop\Universidad\SSD\APE6_PowerBI_AdventureWorksDW\powerbi"
if (Test-Path $rootDir) {
    Remove-Item -Path $rootDir -Recurse -Force
}
New-Item -ItemType Directory -Path $rootDir -Force | Out-Null

$smDir      = Join-Path $rootDir "APE6_Dashboard_FactInternetSales.SemanticModel"
$smDefDir   = Join-Path $smDir "definition"
$repDir     = Join-Path $rootDir "APE6_Dashboard_FactInternetSales.Report"
$repDefDir  = Join-Path $repDir "definition"
$resPkgDir  = Join-Path $repDir "StaticResources\SharedResources\BaseThemes"

New-Item -ItemType Directory -Path $smDefDir -Force | Out-Null
New-Item -ItemType Directory -Path $repDefDir -Force | Out-Null
New-Item -ItemType Directory -Path $resPkgDir -Force | Out-Null

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# ==============================================================================
# 1. ARCHIVO RAÍZ .pbip Y METADATOS DE PLATAFORMA
# ==============================================================================
$pbipJson = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/pbip/pbipProperties/1.0.0/schema.json",
  "version": "1.0",
  "artifacts": [
    {
      "report": {
        "path": "APE6_Dashboard_FactInternetSales.Report"
      }
    }
  ],
  "settings": {
    "enableAutoRecovery": true
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $rootDir "APE6_Dashboard_FactInternetSales.pbip"), $pbipJson, $utf8NoBom)

$smPlatform = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json",
  "metadata": {
    "type": "SemanticModel",
    "displayName": "APE6_Dashboard_FactInternetSales"
  },
  "config": {
    "version": "2.0",
    "logicalId": "a6e60001-0001-4001-8001-000000000001"
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $smDir ".platform"), $smPlatform, $utf8NoBom)

$pbismJson = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/item/semanticModel/definitionProperties/1.0.0/schema.json",
  "version": "4.2",
  "settings": {}
}
'@
[System.IO.File]::WriteAllText((Join-Path $smDir "definition.pbism"), $pbismJson, $utf8NoBom)

# ==============================================================================
# 2. CONSTRUCCIÓN DEL MODELO TABULAR (TOM -> TMDL) CONECTADO A .\TABULAR
# ==============================================================================
$db = New-Object Microsoft.AnalysisServices.Tabular.Database
$db.Name = "APE6_Dashboard_FactInternetSales"
$db.CompatibilityLevel = 1600

$model = New-Object Microsoft.AnalysisServices.Tabular.Model
$model.Name = "Model"
$model.Culture = "es-EC"
$model.DefaultPowerBIDataSourceVersion = [Microsoft.AnalysisServices.Tabular.PowerBIDataSourceVersion]::PowerBI_V3
$model.DiscourageImplicitMeasures = $false
$db.Model = $model

$annOrder = New-Object Microsoft.AnalysisServices.Tabular.Annotation
$annOrder.Name = "PBI_QueryOrder"
$annOrder.Value = '["DimDate","DimProduct","DimCustomer","DimSalesTerritory","DimPromotion","FactInternetSales"]'
$model.Annotations.Add($annOrder)

$annTool = New-Object Microsoft.AnalysisServices.Tabular.Annotation
$annTool.Name = "__PBI_TimeIntelligenceEnabled"
$annTool.Value = "0"
$model.Annotations.Add($annTool)

function New-MTable {
    param(
        [string]$TableName,
        [string]$ViewName,
        [string]$Description,
        [array]$Columns,
        [string]$DataCategory = ""
    )
    $t = New-Object Microsoft.AnalysisServices.Tabular.Table
    $t.Name = $TableName
    $t.LineageTag = [guid]::NewGuid().ToString()
    $t.Description = $Description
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
        $t.Columns.Add($col)
    }

    $part = New-Object Microsoft.AnalysisServices.Tabular.Partition
    $part.Name = $TableName
    $part.Mode = [Microsoft.AnalysisServices.Tabular.ModeType]::Import
    $mSrc = New-Object Microsoft.AnalysisServices.Tabular.MPartitionSource
    $mSrc.Expression = @"
let
    Origen = Sql.Database(".\TABULAR", "AdventureWorks_BI_DM"),
    Tabla = Origen{[Schema="dbo",Item="$ViewName"]}[Data]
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
$Sum_Sum  = [Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum

# --- 1. DimDate ---
$tDate = New-MTable -TableName "DimDate" -ViewName "vw_APE6_DimDate" -DataCategory "Time" -Description "Dimensión Calendario (2010-2014) con jerarquía y ordenación cronológica." -Columns @(
    @{ Name="DateKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="FullDateAlternateKey"; Type=$DT_Date; Format="yyyy-MM-dd"; IsKey=$true },
    @{ Name="Anio"; Type=$DT_Int; Format="0" },
    @{ Name="Trimestre"; Type=$DT_Str },
    @{ Name="CalendarQuarter"; Type=$DT_Int; Hidden=$true },
    @{ Name="Mes"; Type=$DT_Str },
    @{ Name="MonthNumberOfYear"; Type=$DT_Int; Hidden=$true },
    @{ Name="DiaSemana"; Type=$DT_Str },
    @{ Name="AnioMes"; Type=$DT_Str },
    @{ Name="AnioMesOrden"; Type=$DT_Int; Hidden=$true }
)
$tDate.Columns["Mes"].SortByColumn = $tDate.Columns["MonthNumberOfYear"]
$tDate.Columns["Trimestre"].SortByColumn = $tDate.Columns["CalendarQuarter"]
$tDate.Columns["AnioMes"].SortByColumn = $tDate.Columns["AnioMesOrden"]

$hCal = New-Object Microsoft.AnalysisServices.Tabular.Hierarchy
$hCal.Name = "Calendario"
$hCal.LineageTag = [guid]::NewGuid().ToString()
$l0 = New-Object Microsoft.AnalysisServices.Tabular.Level; $l0.Name = "Anio"; $l0.Ordinal = 0; $l0.Column = $tDate.Columns["Anio"]; $l0.LineageTag = [guid]::NewGuid().ToString(); $hCal.Levels.Add($l0)
$l1 = New-Object Microsoft.AnalysisServices.Tabular.Level; $l1.Name = "Trimestre"; $l1.Ordinal = 1; $l1.Column = $tDate.Columns["Trimestre"]; $l1.LineageTag = [guid]::NewGuid().ToString(); $hCal.Levels.Add($l1)
$l2 = New-Object Microsoft.AnalysisServices.Tabular.Level; $l2.Name = "Mes"; $l2.Ordinal = 2; $l2.Column = $tDate.Columns["Mes"]; $l2.LineageTag = [guid]::NewGuid().ToString(); $hCal.Levels.Add($l2)
$tDate.Hierarchies.Add($hCal)
$model.Tables.Add($tDate)

# --- 2. DimProduct ---
$tProd = New-MTable -TableName "DimProduct" -ViewName "vw_APE6_DimProduct" -Description "Catálogo de productos AdventureWorksDW con Categoría y Subcategoría." -Columns @(
    @{ Name="ProductKey"; Type=$DT_Int; Hidden=$true; IsKey=$true },
    @{ Name="CodigoProducto"; Type=$DT_Str },
    @{ Name="Producto"; Type=$DT_Str },
    @{ Name="Categoria"; Type=$DT_Str },
    @{ Name="Subcategoria"; Type=$DT_Str },
    @{ Name="Color"; Type=$DT_Str },
    @{ Name="CostoEstandar"; Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00" },
    @{ Name="PrecioLista"; Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00" }
)
$ccMargen = New-Object Microsoft.AnalysisServices.Tabular.CalculatedColumn
$ccMargen.Name = "MargenUnitario"
$ccMargen.DataType = $DT_Dec
$ccMargen.Expression = "DimProduct[PrecioLista] - DimProduct[CostoEstandar]"
$ccMargen.FormatString = "\$#,0.00;(\$#,0.00);\$#,0.00"
$ccMargen.LineageTag = [guid]::NewGuid().ToString()
$tProd.Columns.Add($ccMargen)

$ccSegP = New-Object Microsoft.AnalysisServices.Tabular.CalculatedColumn
$ccSegP.Name = "SegmentoPrecio"
$ccSegP.DataType = $DT_Str
$ccSegP.Expression = 'IF(DimProduct[PrecioLista] >= 1000, "Premium", IF(DimProduct[PrecioLista] >= 100, "Intermedio", "Basico"))'
$ccSegP.LineageTag = [guid]::NewGuid().ToString()
$tProd.Columns.Add($ccSegP)

$hProd = New-Object Microsoft.AnalysisServices.Tabular.Hierarchy
$hProd.Name = "Jerarquia_Producto"
$hProd.LineageTag = [guid]::NewGuid().ToString()
$lp0 = New-Object Microsoft.AnalysisServices.Tabular.Level; $lp0.Name = "Categoria"; $lp0.Ordinal = 0; $lp0.Column = $tProd.Columns["Categoria"]; $lp0.LineageTag = [guid]::NewGuid().ToString(); $hProd.Levels.Add($lp0)
$lp1 = New-Object Microsoft.AnalysisServices.Tabular.Level; $lp1.Name = "Subcategoria"; $lp1.Ordinal = 1; $lp1.Column = $tProd.Columns["Subcategoria"]; $lp1.LineageTag = [guid]::NewGuid().ToString(); $hProd.Levels.Add($lp1)
$lp2 = New-Object Microsoft.AnalysisServices.Tabular.Level; $lp2.Name = "Producto"; $lp2.Ordinal = 2; $lp2.Column = $tProd.Columns["Producto"]; $lp2.LineageTag = [guid]::NewGuid().ToString(); $hProd.Levels.Add($lp2)
$tProd.Hierarchies.Add($hProd)
$model.Tables.Add($tProd)

# --- 3. DimCustomer ---
$tCust = New-MTable -TableName "DimCustomer" -ViewName "vw_APE6_DimCustomer" -Description "Clientes de canal Internet enriquecidos con Geografía y Segmento de Ingreso." -Columns @(
    @{ Name="CustomerKey"; Type=$DT_Int; Hidden=$true; IsKey=$true },
    @{ Name="NombreCliente"; Type=$DT_Str },
    @{ Name="Genero"; Type=$DT_Str },
    @{ Name="Educacion"; Type=$DT_Str },
    @{ Name="Ocupacion"; Type=$DT_Str },
    @{ Name="Ciudad"; Type=$DT_Str },
    @{ Name="Pais"; Type=$DT_Str },
    @{ Name="IngresoAnual"; Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00" }
)
$ccSegI = New-Object Microsoft.AnalysisServices.Tabular.CalculatedColumn
$ccSegI.Name = "SegmentoIngreso"
$ccSegI.DataType = $DT_Str
$ccSegI.Expression = 'IF(DimCustomer[IngresoAnual] >= 80000, "Alto", IF(DimCustomer[IngresoAnual] >= 40000, "Medio", "Estandar"))'
$ccSegI.LineageTag = [guid]::NewGuid().ToString()
$tCust.Columns.Add($ccSegI)
$model.Tables.Add($tCust)

# --- 4. DimSalesTerritory ---
$tTerr = New-MTable -TableName "DimSalesTerritory" -ViewName "vw_APE6_DimSalesTerritory" -Description "Territorios comerciales con jerarquía Grupo -> País -> Región." -Columns @(
    @{ Name="SalesTerritoryKey"; Type=$DT_Int; Hidden=$true; IsKey=$true },
    @{ Name="Grupo"; Type=$DT_Str },
    @{ Name="Pais"; Type=$DT_Str },
    @{ Name="Region"; Type=$DT_Str }
)
$hGeo = New-Object Microsoft.AnalysisServices.Tabular.Hierarchy
$hGeo.Name = "Geografia_Ventas"
$hGeo.LineageTag = [guid]::NewGuid().ToString()
$lg0 = New-Object Microsoft.AnalysisServices.Tabular.Level; $lg0.Name = "Grupo"; $lg0.Ordinal = 0; $lg0.Column = $tTerr.Columns["Grupo"]; $lg0.LineageTag = [guid]::NewGuid().ToString(); $hGeo.Levels.Add($lg0)
$lg1 = New-Object Microsoft.AnalysisServices.Tabular.Level; $lg1.Name = "Pais"; $lg1.Ordinal = 1; $lg1.Column = $tTerr.Columns["Pais"]; $lg1.LineageTag = [guid]::NewGuid().ToString(); $hGeo.Levels.Add($lg1)
$lg2 = New-Object Microsoft.AnalysisServices.Tabular.Level; $lg2.Name = "Region"; $lg2.Ordinal = 2; $lg2.Column = $tTerr.Columns["Region"]; $lg2.LineageTag = [guid]::NewGuid().ToString(); $hGeo.Levels.Add($lg2)
$tTerr.Hierarchies.Add($hGeo)
$model.Tables.Add($tTerr)

# --- 5. DimPromotion ---
$tPromo = New-MTable -TableName "DimPromotion" -ViewName "vw_APE6_DimPromotion" -Description "Campañas promocionales aplicadas a ventas por Internet." -Columns @(
    @{ Name="PromotionKey"; Type=$DT_Int; Hidden=$true; IsKey=$true },
    @{ Name="Promocion"; Type=$DT_Str },
    @{ Name="TipoPromocion"; Type=$DT_Str },
    @{ Name="CategoriaPromocion"; Type=$DT_Str },
    @{ Name="PorcentajeDescuento"; Type=$DT_Dec; Format="0.00%" }
)
$model.Tables.Add($tPromo)

# --- 6. FactInternetSales (Tabla de Hechos Central + Columnas Formateadas + 12 Medidas DAX) ---
$tFact = New-MTable -TableName "FactInternetSales" -ViewName "vw_APE6_FactInternetSales" -Description "Tabla de hechos central FactInternetSales (60,398 transacciones) con columnas formateadas y medidas DAX." -Columns @(
    @{ Name="SalesOrderNumber"; Type=$DT_Str },
    @{ Name="SalesOrderLineNumber"; Type=$DT_Int; Hidden=$true },
    @{ Name="OrderDateKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="ProductKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="CustomerKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="SalesTerritoryKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="PromotionKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="OrderDate"; Type=$DT_Date; Format="yyyy-MM-dd" },
    @{ Name="DueDate"; Type=$DT_Date; Format="yyyy-MM-dd" },
    @{ Name="ShipDate"; Type=$DT_Date; Format="yyyy-MM-dd" },
    @{ Name="OrderQuantity"; Type=$DT_Int; Format="#,0"; SummarizeBy=$Sum_Sum },
    @{ Name="UnitPrice"; Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00" },
    @{ Name="SalesAmount"; Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00"; SummarizeBy=$Sum_Sum },
    @{ Name="TotalProductCost"; Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00"; SummarizeBy=$Sum_Sum },
    @{ Name="TaxAmt"; Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00"; SummarizeBy=$Sum_Sum },
    @{ Name="Freight"; Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00"; SummarizeBy=$Sum_Sum }
)

$ccUtil = New-Object Microsoft.AnalysisServices.Tabular.CalculatedColumn
$ccUtil.Name = "UtilidadLinea"
$ccUtil.DataType = $DT_Dec
$ccUtil.Expression = "FactInternetSales[SalesAmount] - FactInternetSales[TotalProductCost]"
$ccUtil.FormatString = "\$#,0.00;(\$#,0.00);\$#,0.00"
$ccUtil.LineageTag = [guid]::NewGuid().ToString()
$tFact.Columns.Add($ccUtil)

function Add-FactMeasure {
    param([string]$Name, [string]$Expression, [string]$Format, [string]$Folder)
    $m = New-Object Microsoft.AnalysisServices.Tabular.Measure
    $m.Name = $Name
    $m.Expression = $Expression
    $m.FormatString = $Format
    $m.DisplayFolder = $Folder
    $m.LineageTag = [guid]::NewGuid().ToString()
    $tFact.Measures.Add($m)
}

Add-FactMeasure -Name "Ventas Totales"       -Expression "SUM(FactInternetSales[SalesAmount])" -Format "`$#,0.00;(`$#,0.00);`$#,0.00" -Folder "01. Indicadores Financieros"
Add-FactMeasure -Name "Costo Total"          -Expression "SUM(FactInternetSales[TotalProductCost])" -Format "`$#,0.00;(`$#,0.00);`$#,0.00" -Folder "01. Indicadores Financieros"
Add-FactMeasure -Name "Utilidad Bruta"       -Expression "[Ventas Totales] - [Costo Total]" -Format "`$#,0.00;(`$#,0.00);`$#,0.00" -Folder "01. Indicadores Financieros"
Add-FactMeasure -Name "Margen Bruto %"       -Expression "DIVIDE([Utilidad Bruta], [Ventas Totales], 0)" -Format "0.00%" -Folder "01. Indicadores Financieros"
Add-FactMeasure -Name "Impuestos Totales"    -Expression "SUM(FactInternetSales[TaxAmt])" -Format "`$#,0.00;(`$#,0.00);`$#,0.00" -Folder "01. Indicadores Financieros"
Add-FactMeasure -Name "Flete Total"          -Expression "SUM(FactInternetSales[Freight])" -Format "`$#,0.00;(`$#,0.00);`$#,0.00" -Folder "01. Indicadores Financieros"
Add-FactMeasure -Name "Unidades Vendidas"    -Expression "SUM(FactInternetSales[OrderQuantity])" -Format "#,0" -Folder "02. Indicadores Operativos"
Add-FactMeasure -Name "Total Ordenes"        -Expression "DISTINCTCOUNT(FactInternetSales[SalesOrderNumber])" -Format "#,0" -Folder "02. Indicadores Operativos"
Add-FactMeasure -Name "Ticket Promedio"      -Expression "DIVIDE([Ventas Totales], [Total Ordenes], 0)" -Format "`$#,0.00;(`$#,0.00);`$#,0.00" -Folder "02. Indicadores Operativos"
Add-FactMeasure -Name "Clientes Activos"     -Expression "DISTINCTCOUNT(FactInternetSales[CustomerKey])" -Format "#,0" -Folder "02. Indicadores Operativos"
Add-FactMeasure -Name "Ventas Anio Anterior" -Expression "CALCULATE([Ventas Totales], SAMEPERIODLASTYEAR(DimDate[FullDateAlternateKey]))" -Format "`$#,0.00;(`$#,0.00);`$#,0.00" -Folder "03. Inteligencia de Tiempo"
Add-FactMeasure -Name "Crecimiento YoY %"    -Expression "VAR Prev = [Ventas Anio Anterior] RETURN IF(NOT ISBLANK(Prev), DIVIDE([Ventas Totales] - Prev, Prev, 0))" -Format "0.00%" -Folder "03. Inteligencia de Tiempo"

$model.Tables.Add($tFact)

# --- Relaciones 1:N Unidireccionales ---
function Add-Rel {
    param([string]$Name, $FromCol, $ToCol)
    $rel = New-Object Microsoft.AnalysisServices.Tabular.SingleColumnRelationship
    $rel.Name = $Name
    $rel.FromColumn = $FromCol
    $rel.ToColumn = $ToCol
    $rel.FromCardinality = [Microsoft.AnalysisServices.Tabular.RelationshipEndCardinality]::Many
    $rel.ToCardinality = [Microsoft.AnalysisServices.Tabular.RelationshipEndCardinality]::One
    $rel.CrossFilteringBehavior = [Microsoft.AnalysisServices.Tabular.CrossFilteringBehavior]::OneDirection
    $rel.IsActive = $true
    $model.Relationships.Add($rel)
}

Add-Rel "Rel_Fact_DimDate"           $tFact.Columns["OrderDateKey"]      $tDate.Columns["DateKey"]
Add-Rel "Rel_Fact_DimProduct"        $tFact.Columns["ProductKey"]        $tProd.Columns["ProductKey"]
Add-Rel "Rel_Fact_DimCustomer"       $tFact.Columns["CustomerKey"]       $tCust.Columns["CustomerKey"]
Add-Rel "Rel_Fact_DimSalesTerritory" $tFact.Columns["SalesTerritoryKey"] $tTerr.Columns["SalesTerritoryKey"]
Add-Rel "Rel_Fact_DimPromotion"      $tFact.Columns["PromotionKey"]      $tPromo.Columns["PromotionKey"]

# Serializar a TMDL
[Microsoft.AnalysisServices.Tabular.TmdlSerializer]::SerializeDatabaseToFolder($db, $smDefDir)
Write-Host "SemanticModel TMDL serializado en: $smDefDir"

# ==============================================================================
# 3. DEFINICIÓN DEL REPORTE PBIR (2 PÁGINAS DE DASHBOARD EJECUTIVO)
# ==============================================================================
$repPlatform = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json",
  "metadata": {
    "type": "Report",
    "displayName": "APE6_Dashboard_FactInternetSales"
  },
  "config": {
    "version": "2.0",
    "logicalId": "a6e60002-0002-4002-8002-000000000002"
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $repDir ".platform"), $repPlatform, $utf8NoBom)

$pbirJson = @'
{
  "$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definitionProperties/2.0.0/schema.json",
  "version": "4.0",
  "datasetReference": {
    "byPath": {
      "path": "../APE6_Dashboard_FactInternetSales.SemanticModel"
    }
  }
}
'@
[System.IO.File]::WriteAllText((Join-Path $repDir "definition.pbir"), $pbirJson, $utf8NoBom)

# Copiar el tema base Fluent2-CY26SU10 desde el proyecto existente
Copy-Item "c:\Users\Matius\Desktop\Universidad\SSD\powerbi\AdventureWorks_Rentabilidad.Report\StaticResources\SharedResources\BaseThemes\Fluent2-CY26SU10.json" -Destination (Join-Path $resPkgDir "Fluent2-CY26SU10.json") -Force
Copy-Item "c:\Users\Matius\Desktop\Universidad\SSD\powerbi\AdventureWorks_Rentabilidad.Report\definition\report.json" -Destination (Join-Path $repDefDir "report.json") -Force
Copy-Item "c:\Users\Matius\Desktop\Universidad\SSD\powerbi\AdventureWorks_Rentabilidad.Report\definition\version.json" -Destination (Join-Path $repDefDir "version.json") -Force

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
                                            fontSize = "17pt"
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
                    projections = @( (New-MeasureField "FactInternetSales" $measureName) )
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
                        show = @{ expr = @{ Literal = @{ Value = "false" } } }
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
    foreach ($m in $colMeasures) { $yProjs += (New-MeasureField "FactInternetSales" $m) }
    $y2Projs = @()
    foreach ($m in $lineMeasures) { $y2Projs += (New-MeasureField "FactInternetSales" $m) }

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
    foreach ($m in $measures) { $yProjs += (New-MeasureField "FactInternetSales" $m) }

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
        @{ Measure = @{ Expression = @{ SourceRef = @{ Entity = "FactInternetSales" } }; Property = $measures[0] } }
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

function New-TableVisual($name, $title, $subtitle, $cols, $measures, $sortMeasure, $x, $y, $w, $h, $z=330) {
    $projs = @()
    foreach ($c in $cols) {
        $p = New-ColField $c.Entity $c.Prop
        $p.active = $true
        $projs += $p
    }
    foreach ($m in $measures) {
        $mp = New-MeasureField "FactInternetSales" $m
        $mp.active = $true
        $projs += $mp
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
                    field = @{ Measure = @{ Expression = @{ SourceRef = @{ Entity = "FactInternetSales" } }; Property = $sortMeasure } }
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

function Write-ReportPage($pageId, $displayName, $visuals) {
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
    [System.IO.File]::WriteAllText((Join-Path $pageDir "page.json"), ($pageObj | ConvertTo-Json -Depth 25), $utf8NoBom)

    foreach ($vis in $visuals) {
        $vDir = Join-Path $pageDir "visuals\$($vis.name)"
        New-Item -ItemType Directory -Path $vDir -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $vDir "visual.json"), ($vis | ConvertTo-Json -Depth 25), $utf8NoBom)
    }
}

$p1 = "20000000000000000001"
$p2 = "20000000000000000002"

$pagesMeta = @{
    '$schema' = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/pagesMetadata/1.1.0/schema.json"
    pageOrder = @($p1, $p2)
    activePageName = $p1
}
New-Item -ItemType Directory -Path (Join-Path $repDefDir "pages") -Force | Out-Null
[System.IO.File]::WriteAllText((Join-Path $repDefDir "pages\pages.json"), ($pagesMeta | ConvertTo-Json -Depth 10), $utf8NoBom)

# --- PÁGINA 1: Dashboard Ejecutivo de Ventas por Internet (FactInternetSales) ---
Write-ReportPage $p1 "1. Dashboard Ventas Internet" @(
    (New-HeaderTextbox "p1_hdr" "AdventureWorksDW — Dashboard Ejecutivo de Ventas (FactInternetSales)" "Análisis Tabular y Gráfico en Power BI conectado a DESTROYER\TABULAR (60,398 filas | Ingresos: `$29.36M | Margen: 41.15%)."),
    (New-Slicer "p1_s1" "DimDate" "Anio" "Año Calendario" 1024 16 280 76 101),
    (New-Slicer "p1_s2" "DimProduct" "Categoria" "Categoría Producto" 1320 16 280 76 102),
    (New-Slicer "p1_s3" "DimSalesTerritory" "Grupo" "Región Comercial" 1616 16 280 76 103),

    (New-KpiCard "p1_k1" "Ventas Totales" "Ventas Totales (SalesAmount)" 24 108 456 116 201 "#0F2942"),
    (New-KpiCard "p1_k2" "Utilidad Bruta" "Utilidad Bruta Total" 496 108 456 116 202 "#118DFF"),
    (New-KpiCard "p1_k3" "Margen Bruto %" "Margen Bruto %" 968 108 456 116 203 "#0D9488"),
    (New-KpiCard "p1_k4" "Total Ordenes" "Total Órdenes Únicas" 1440 108 456 116 204 "#D97706"),

    (New-ComboChart "p1_v1" "Evolución Mensual: Ventas Totales y Utilidad Bruta vs Margen Bruto %" "Desempeño histórico de FactInternetSales (2010–2014) con inteligencia de tiempo DAX" "DimDate" "AnioMes" @("Ventas Totales","Utilidad Bruta") @("Margen Bruto %") 24 240 928 396 301),
    (New-BarOrColChart "p1_v2" "clusteredBarChart" "Ventas Totales y Utilidad Bruta por País (DimSalesTerritory)" "United States (`$9.39M) y Australia (`$9.06M) concentran el 62.8% de la facturación global" "DimSalesTerritory" "Pais" $null $null @("Ventas Totales","Utilidad Bruta") 968 240 928 396 302 $true),
    (New-BarOrColChart "p1_v3" "clusteredColumnChart" "Composición de Ventas por Categoría y Segmento de Precio" "Bikes concentra `$28.32M (96.46%), mientras Accessories alcanza el mayor margen relativo (62.60%)" "DimProduct" "Categoria" "DimProduct" "SegmentoPrecio" @("Ventas Totales") 24 652 760 404 303 $true),
    (New-TableVisual "p1_v4" "Análisis Tabular Detallado por Categoría y Subcategoría (FactInternetSales)" "Cumplimiento de análisis profesional en forma tabular: unidades, órdenes, ingresos, costos, utilidad y margen" @(
        @{Entity="DimProduct";Prop="Categoria"},
        @{Entity="DimProduct";Prop="Subcategoria"}
    ) @("Unidades Vendidas","Total Ordenes","Ventas Totales","Costo Total","Utilidad Bruta","Margen Bruto %","Ticket Promedio") "Ventas Totales" 800 652 1096 404 304)
)

# --- PÁGINA 2: Clientes, Promociones y Tendencia Estacional ---
Write-ReportPage $p2 "2. Clientes y Promociones" @(
    (New-HeaderTextbox "p2_hdr" "AdventureWorksDW — Segmentación de Clientes, Promociones y Estacionalidad" "Análisis demográfico (DimCustomer), efectividad de campañas (DimPromotion) y comportamiento mensual (DimDate)."),
    (New-Slicer "p2_s1" "DimCustomer" "SegmentoIngreso" "Segmento Ingreso" 1024 16 280 76 101),
    (New-Slicer "p2_s2" "DimCustomer" "Genero" "Género Cliente" 1320 16 280 76 102),
    (New-Slicer "p2_s3" "DimPromotion" "TipoPromocion" "Tipo Promoción" 1616 16 280 76 103),

    (New-KpiCard "p2_k1" "Clientes Activos" "Clientes Activos Únicos" 24 108 456 116 201 "#0F2942"),
    (New-KpiCard "p2_k2" "Unidades Vendidas" "Unidades Vendidas (OrderQuantity)" 496 108 456 116 202 "#118DFF"),
    (New-KpiCard "p2_k3" "Ticket Promedio" "Ticket Promedio por Orden" 968 108 456 116 203 "#0D9488"),
    (New-KpiCard "p2_k4" "Impuestos Totales" "Impuestos Recaudados (TaxAmt)" 1440 108 456 116 204 "#D97706"),

    (New-ComboChart "p2_v1" "Estacionalidad Mensual: Ventas Totales, Utilidad Bruta y Margen %" "Ordenación cronológica de meses mediante SortByColumn (MonthNumberOfYear)" "DimDate" "Mes" @("Ventas Totales","Utilidad Bruta") @("Margen Bruto %") 24 240 928 396 301),
    (New-BarOrColChart "p2_v2" "clusteredBarChart" "Ventas Totales por Ocupación y Segmento de Ingreso (DimCustomer)" "Profesionales y cargos de gestión lideran la demanda de bicicletas de gama alta" "DimCustomer" "Ocupacion" "DimCustomer" "SegmentoIngreso" @("Ventas Totales") 968 240 928 396 302 $true),
    (New-TableVisual "p2_v3" "Matriz Tabular de Desempeño por Campaña Promocional y Costos Logísticos" "Auditoría de órdenes, unidades, ventas, costos, utilidad bruta, margen, impuestos y flete por promoción" @(
        @{Entity="DimPromotion";Prop="Promocion"},
        @{Entity="DimPromotion";Prop="TipoPromocion"},
        @{Entity="DimPromotion";Prop="CategoriaPromocion"}
    ) @("Total Ordenes","Unidades Vendidas","Ventas Totales","Costo Total","Utilidad Bruta","Margen Bruto %","Impuestos Totales","Flete Total") "Ventas Totales" 24 652 1872 404 303)
)

Write-Host "Proyecto Power BI (.pbip) de APE 6 generado exitosamente en: $rootDir"
