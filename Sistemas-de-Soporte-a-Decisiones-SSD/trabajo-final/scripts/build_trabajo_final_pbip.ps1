$ErrorActionPreference = "Stop"

# Cargar ensamblados TOM desde SQL Server 170
Add-Type -Path "C:\Program Files\Microsoft SQL Server\170\DTS\Binn\Microsoft.AnalysisServices.Core.dll"
Add-Type -Path "C:\Program Files\Microsoft SQL Server\170\DTS\Binn\Microsoft.AnalysisServices.Tabular.dll"

$rootDir = "C:\Users\Matius\Desktop\Universidad\SSD\trabajo-final\powerbi"
if (Test-Path $rootDir) {
    Remove-Item -Path $rootDir -Recurse -Force
}
New-Item -ItemType Directory -Path $rootDir -Force | Out-Null

$projName   = "DW_Logistica_CentroControl"
$smDir      = Join-Path $rootDir "$projName.SemanticModel"
$smDefDir   = Join-Path $smDir "definition"
$repDir     = Join-Path $rootDir "$projName.Report"
$repDefDir  = Join-Path $repDir "definition"
$resPkgDir  = Join-Path $repDir "StaticResources\SharedResources\BaseThemes"

New-Item -ItemType Directory -Path $smDefDir -Force | Out-Null
New-Item -ItemType Directory -Path $repDefDir -Force | Out-Null
New-Item -ItemType Directory -Path $resPkgDir -Force | Out-Null

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

# ==============================================================================
# 1. ARCHIVO RAÍZ .pbip Y METADATOS DE PLATAFORMA
# ==============================================================================
$pbipJson = @"
{
  "`$schema": "https://developer.microsoft.com/json-schemas/fabric/pbip/pbipProperties/1.0.0/schema.json",
  "version": "1.0",
  "artifacts": [
    {
      "report": {
        "path": "$projName.Report"
      }
    }
  ],
  "settings": {
    "enableAutoRecovery": true
  }
}
"@
[System.IO.File]::WriteAllText((Join-Path $rootDir "$projName.pbip"), $pbipJson, $utf8NoBom)

$smPlatform = @"
{
  "`$schema": "https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json",
  "metadata": {
    "type": "SemanticModel",
    "displayName": "$projName"
  },
  "config": {
    "version": "2.0",
    "logicalId": "d1060001-0001-4001-8001-000000000001"
  }
}
"@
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
# 2. MODELO EN ESTRELLA (TOM -> TMDL) CONECTADO A .\TABULAR / DW_Logistica
#    6 Dimensiones + 3 Hechos + tabla _Medidas (25 medidas DAX)
# ==============================================================================
$db = New-Object Microsoft.AnalysisServices.Tabular.Database
$db.Name = $projName
$db.CompatibilityLevel = 1600

$model = New-Object Microsoft.AnalysisServices.Tabular.Model
$model.Name = "Model"
$model.Culture = "es-EC"
$model.DefaultPowerBIDataSourceVersion = [Microsoft.AnalysisServices.Tabular.PowerBIDataSourceVersion]::PowerBI_V3
$model.DiscourageImplicitMeasures = $false
$db.Model = $model

$annOrder = New-Object Microsoft.AnalysisServices.Tabular.Annotation
$annOrder.Name = "PBI_QueryOrder"
$annOrder.Value = '["DimFecha","DimTransportista","DimGeografia","DimProducto","DimProveedor","DimUbicacion","FactEnvios","FactCompras","FactInventario","_Medidas"]'
$model.Annotations.Add($annOrder)

$annTime = New-Object Microsoft.AnalysisServices.Tabular.Annotation
$annTime.Name = "__PBI_TimeIntelligenceEnabled"
$annTime.Value = "0"
$model.Annotations.Add($annTime)

function New-SqlTable {
    param(
        [string]$TableName,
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
    Origen = Sql.Database(".\TABULAR", "DW_Logistica"),
    Tabla = Origen{[Schema="dbo",Item="$TableName"]}[Data]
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

$DT_Int  = [Microsoft.AnalysisServices.Tabular.DataType]::Int64
$DT_Str  = [Microsoft.AnalysisServices.Tabular.DataType]::String
$DT_Dec  = [Microsoft.AnalysisServices.Tabular.DataType]::Decimal
$DT_Date = [Microsoft.AnalysisServices.Tabular.DataType]::DateTime
$DT_Bool = [Microsoft.AnalysisServices.Tabular.DataType]::Boolean
$Sum_Sum = [Microsoft.AnalysisServices.Tabular.AggregateFunction]::Sum

# --- 1. DimFecha (Marcada como tabla de fechas, ordenación de Mes y DiaSemana) ---
$tFecha = New-SqlTable -TableName "DimFecha" -DataCategory "Time" -Description "Calendario conformado continuo que cubre pedidos, vencimientos y envíos." -Columns @(
    @{ Name="FechaKey";      Type=$DT_Int;  Hidden=$true },
    @{ Name="Fecha";         Type=$DT_Date; Format="yyyy-MM-dd"; IsKey=$true },
    @{ Name="Anio";          Type=$DT_Int;  Format="0" },
    @{ Name="Trimestre";     Type=$DT_Int;  Format="0" },
    @{ Name="MesNum";        Type=$DT_Int;  Hidden=$true },
    @{ Name="Mes";           Type=$DT_Str },
    @{ Name="AnioMes";       Type=$DT_Str },
    @{ Name="DiaSemanaNum";  Type=$DT_Int;  Hidden=$true },
    @{ Name="DiaSemana";     Type=$DT_Str },
    @{ Name="EsFinDeSemana"; Type=$DT_Bool }
)
$tFecha.Columns["Mes"].SortByColumn       = $tFecha.Columns["MesNum"]
$tFecha.Columns["DiaSemana"].SortByColumn = $tFecha.Columns["DiaSemanaNum"]
$model.Tables.Add($tFecha)

# --- 2. DimTransportista ---
$tTrans = New-SqlTable -TableName "DimTransportista" -Description "Transportistas (ShipMethod) con SLA contractual en días y penalidad diaria del 2%." -Columns @(
    @{ Name="TransportistaKey"; Type=$DT_Int; Hidden=$true; IsKey=$true },
    @{ Name="Transportista";    Type=$DT_Str },
    @{ Name="CostoBase";        Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00" },
    @{ Name="TarifaPorLibra";   Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00" },
    @{ Name="SLADias";          Type=$DT_Int; Format="0" },
    @{ Name="PenalidadPctDia";  Type=$DT_Dec; Format="0.00%" }
)
$model.Tables.Add($tTrans)

# --- 3. DimGeografia ---
$tGeo = New-SqlTable -TableName "DimGeografia" -Description "Rutas geográficas: país, provincia, región y territorio de ventas." -Columns @(
    @{ Name="GeografiaKey";    Type=$DT_Int; Hidden=$true; IsKey=$true },
    @{ Name="Provincia";       Type=$DT_Str },
    @{ Name="CodigoPais";      Type=$DT_Str },
    @{ Name="Pais";            Type=$DT_Str },
    @{ Name="RegionVentas";    Type=$DT_Str },
    @{ Name="TerritorioVenta"; Type=$DT_Str }
)
$hGeo = New-Object Microsoft.AnalysisServices.Tabular.Hierarchy
$hGeo.Name = "Ruta Geográfica"
$hGeo.LineageTag = [guid]::NewGuid().ToString()
$lg0 = New-Object Microsoft.AnalysisServices.Tabular.Level; $lg0.Name = "RegionVentas"; $lg0.Ordinal = 0; $lg0.Column = $tGeo.Columns["RegionVentas"]; $lg0.LineageTag = [guid]::NewGuid().ToString(); $hGeo.Levels.Add($lg0)
$lg1 = New-Object Microsoft.AnalysisServices.Tabular.Level; $lg1.Name = "Pais";         $lg1.Ordinal = 1; $lg1.Column = $tGeo.Columns["Pais"];         $lg1.LineageTag = [guid]::NewGuid().ToString(); $hGeo.Levels.Add($lg1)
$lg2 = New-Object Microsoft.AnalysisServices.Tabular.Level; $lg2.Name = "Provincia";    $lg2.Ordinal = 2; $lg2.Column = $tGeo.Columns["Provincia"];    $lg2.LineageTag = [guid]::NewGuid().ToString(); $hGeo.Levels.Add($lg2)
$tGeo.Hierarchies.Add($hGeo)
$model.Tables.Add($tGeo)

# --- 4. DimProducto ---
$tProd = New-SqlTable -TableName "DimProducto" -Description "Catálogo de productos con categoría, subcategoría, stock de seguridad y punto de reorden." -Columns @(
    @{ Name="ProductoKey";    Type=$DT_Int; Hidden=$true; IsKey=$true },
    @{ Name="Producto";       Type=$DT_Str },
    @{ Name="NumeroProducto"; Type=$DT_Str },
    @{ Name="Color";          Type=$DT_Str },
    @{ Name="Subcategoria";   Type=$DT_Str },
    @{ Name="Categoria";      Type=$DT_Str },
    @{ Name="CostoEstandar";  Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00" },
    @{ Name="StockSeguridad"; Type=$DT_Int; Format="#,0" },
    @{ Name="PuntoReorden";   Type=$DT_Int; Format="#,0" }
)
$model.Tables.Add($tProd)

# --- 5. DimProveedor ---
$tProv = New-SqlTable -TableName "DimProveedor" -Description "Proveedores de compras con calificación crediticia y estado." -Columns @(
    @{ Name="ProveedorKey"; Type=$DT_Int;  Hidden=$true; IsKey=$true },
    @{ Name="Proveedor";    Type=$DT_Str },
    @{ Name="Calificacion"; Type=$DT_Int;  Format="0" },
    @{ Name="Preferido";    Type=$DT_Bool },
    @{ Name="Activo";       Type=$DT_Bool }
)
$model.Tables.Add($tProv)

# --- 6. DimUbicacion ---
$tUbi = New-SqlTable -TableName "DimUbicacion" -Description "Bodegas y centros de almacenamiento físico." -Columns @(
    @{ Name="UbicacionKey"; Type=$DT_Int; Hidden=$true; IsKey=$true },
    @{ Name="Ubicacion";    Type=$DT_Str }
)
$model.Tables.Add($tUbi)

# --- 7. FactEnvios (121,317 líneas de pedido de venta) ---
$tEnvios = New-SqlTable -TableName "FactEnvios" -Description "Hechos de logística de salida: líneas de pedido de venta, flete prorrateado y lead time." -Columns @(
    @{ Name="NumeroPedido";           Type=$DT_Int; Format="0" },
    @{ Name="LineaPedido";            Type=$DT_Int; Hidden=$true },
    @{ Name="FechaPedidoKey";         Type=$DT_Int; Hidden=$true },
    @{ Name="FechaVencimientoKey";    Type=$DT_Int; Hidden=$true },
    @{ Name="FechaEnvioKey";          Type=$DT_Int; Hidden=$true },
    @{ Name="TransportistaKey";       Type=$DT_Int; Hidden=$true },
    @{ Name="GeografiaKey";           Type=$DT_Int; Hidden=$true },
    @{ Name="ProductoKey";            Type=$DT_Int; Hidden=$true },
    @{ Name="Cantidad";               Type=$DT_Int; Format="#,0"; SummarizeBy=$Sum_Sum },
    @{ Name="ImporteLinea";           Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00"; SummarizeBy=$Sum_Sum },
    @{ Name="FleteAsignado";          Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00"; SummarizeBy=$Sum_Sum },
    @{ Name="DiasLeadTime";           Type=$DT_Int; Format="#,0" },
    @{ Name="DiasHolguraVencimiento"; Type=$DT_Int; Format="#,0" },
    @{ Name="DiasRetraso";            Type=$DT_Int; Format="#,0"; SummarizeBy=$Sum_Sum }
)
$model.Tables.Add($tEnvios)

# --- 8. FactCompras (8,845 líneas de orden de compra) ---
$tCompras = New-SqlTable -TableName "FactCompras" -Description "Hechos de logística de entrada: líneas de órdenes de compra, retrasos reales y rechazos." -Columns @(
    @{ Name="NumeroOrdenCompra";      Type=$DT_Int; Format="0" },
    @{ Name="LineaOrdenCompra";       Type=$DT_Int; Hidden=$true },
    @{ Name="FechaPedidoKey";         Type=$DT_Int; Hidden=$true },
    @{ Name="FechaVencimientoKey";    Type=$DT_Int; Hidden=$true },
    @{ Name="FechaEnvioKey";          Type=$DT_Int; Hidden=$true },
    @{ Name="TransportistaKey";       Type=$DT_Int; Hidden=$true },
    @{ Name="ProveedorKey";           Type=$DT_Int; Hidden=$true },
    @{ Name="ProductoKey";            Type=$DT_Int; Hidden=$true },
    @{ Name="GeografiaKey";           Type=$DT_Int; Hidden=$true },
    @{ Name="CantidadOrdenada";       Type=$DT_Int; Format="#,0"; SummarizeBy=$Sum_Sum },
    @{ Name="CantidadRecibida";       Type=$DT_Dec; Format="#,0.00"; SummarizeBy=$Sum_Sum },
    @{ Name="CantidadRechazada";      Type=$DT_Dec; Format="#,0.00"; SummarizeBy=$Sum_Sum },
    @{ Name="ImporteLinea";           Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00"; SummarizeBy=$Sum_Sum },
    @{ Name="FleteAsignado";          Type=$DT_Dec; Format="\$#,0.00;(\$#,0.00);\$#,0.00"; SummarizeBy=$Sum_Sum },
    @{ Name="DiasLeadTime";           Type=$DT_Int; Format="#,0" },
    @{ Name="DiasHolguraVencimiento"; Type=$DT_Int; Format="#,0" },
    @{ Name="DiasRetraso";            Type=$DT_Int; Format="#,0"; SummarizeBy=$Sum_Sum }
)
$model.Tables.Add($tCompras)

# --- 9. FactInventario (1,069 registros producto x ubicación) ---
$tInv = New-SqlTable -TableName "FactInventario" -Description "Existencias físicas actuales por producto y ubicación de almacén." -Columns @(
    @{ Name="ProductoKey";  Type=$DT_Int; Hidden=$true },
    @{ Name="UbicacionKey"; Type=$DT_Int; Hidden=$true },
    @{ Name="Cantidad";     Type=$DT_Int; Format="#,0"; SummarizeBy=$Sum_Sum }
)
$model.Tables.Add($tInv)

# --- 10. Tabla contenedora de medidas: _Medidas ---
$tMed = New-Object Microsoft.AnalysisServices.Tabular.Table
$tMed.Name = "_Medidas"
$tMed.LineageTag = [guid]::NewGuid().ToString()
$tMed.Description = "Tabla contenedora de las 25 medidas DAX del Centro de Control Logístico."

$colDummy = New-Object Microsoft.AnalysisServices.Tabular.DataColumn
$colDummy.Name = "Columna1"
$colDummy.SourceColumn = "Columna1"
$colDummy.DataType = $DT_Str
$colDummy.IsHidden = $true
$colDummy.LineageTag = [guid]::NewGuid().ToString()
$tMed.Columns.Add($colDummy)

$pMed = New-Object Microsoft.AnalysisServices.Tabular.Partition
$pMed.Name = "_Medidas"
$pMed.Mode = [Microsoft.AnalysisServices.Tabular.ModeType]::Import
$mMed = New-Object Microsoft.AnalysisServices.Tabular.MPartitionSource
$mMed.Expression = @'
let
    Origen = #table(type table [Columna1 = text], {})
in
    Origen
'@
$pMed.Source = $mMed
$tMed.Partitions.Add($pMed)

function Add-Measure {
    param([string]$Name, [string]$Expression, [string]$Format, [string]$Folder)
    $m = New-Object Microsoft.AnalysisServices.Tabular.Measure
    $m.Name = $Name
    $m.Expression = $Expression
    $m.FormatString = $Format
    $m.DisplayFolder = $Folder
    $m.LineageTag = [guid]::NewGuid().ToString()
    $tMed.Measures.Add($m)
}

# 01. Envíos (Ventas)
Add-Measure "Pedidos" "DISTINCTCOUNT ( FactEnvios[NumeroPedido] )" "#,0" "01. Envíos (Ventas)"
Add-Measure "Unidades vendidas" "SUM ( FactEnvios[Cantidad] )" "#,0" "01. Envíos (Ventas)"
Add-Measure "Flete total" "SUM ( FactEnvios[FleteAsignado] )" "`$#,0.00;(`$#,0.00);`$#,0.00" "01. Envíos (Ventas)"
Add-Measure "Lead time promedio (días)" "AVERAGEX ( VALUES ( FactEnvios[NumeroPedido] ), CALCULATE ( MAX ( FactEnvios[DiasLeadTime] ) ) )" "0.0000" "01. Envíos (Ventas)"
Add-Measure "Pedidos fuera de SLA" @"
SUMX (
    VALUES ( FactEnvios[NumeroPedido] ),
    VAR _lead = CALCULATE ( MAX ( FactEnvios[DiasLeadTime] ) )
    VAR _sla  = CALCULATE ( MAXX ( FactEnvios, RELATED ( DimTransportista[SLADias] ) ) )
    RETURN IF ( _lead > _sla, 1, 0 )
)
"@ "#,0" "01. Envíos (Ventas)"
Add-Measure "% Cumplimiento SLA" @"
VAR _total = [Pedidos]
RETURN DIVIDE ( _total - [Pedidos fuera de SLA], _total )
"@ "0.00%" "01. Envíos (Ventas)"
Add-Measure "Penalización SLA envíos" @"
SUMX (
    FactEnvios,
    VAR _sla    = RELATED ( DimTransportista[SLADias] )
    VAR _pct    = RELATED ( DimTransportista[PenalidadPctDia] )
    VAR _exceso = MAX ( 0, FactEnvios[DiasLeadTime] - _sla )
    RETURN _exceso * _pct * FactEnvios[FleteAsignado]
)
"@ "`$#,0.00;(`$#,0.00);`$#,0.00" "01. Envíos (Ventas)"

# 02. Compras (Logística de entrada)
Add-Measure "Órdenes de compra" "DISTINCTCOUNT ( FactCompras[NumeroOrdenCompra] )" "#,0" "02. Compras (Entrada)"
Add-Measure "Días de retraso" "SUM ( FactCompras[DiasRetraso] )" "#,0" "02. Compras (Entrada)"
Add-Measure "OC retrasadas (fallos críticos)" "CALCULATE ( DISTINCTCOUNT ( FactCompras[NumeroOrdenCompra] ), FactCompras[DiasRetraso] > 0 )" "#,0" "02. Compras (Entrada)"
Add-Measure "Penalización SLA compras" @"
SUMX (
    FactCompras,
    FactCompras[DiasRetraso]
        * RELATED ( DimTransportista[PenalidadPctDia] )
        * FactCompras[FleteAsignado]
)
"@ "`$#,0.00;(`$#,0.00);`$#,0.00" "02. Compras (Entrada)"
Add-Measure "Penalización total" "[Penalización SLA envíos] + [Penalización SLA compras]" "`$#,0.00;(`$#,0.00);`$#,0.00" "02. Compras (Entrada)"
Add-Measure "Flete compras" "SUM ( FactCompras[FleteAsignado] )" "`$#,0.00;(`$#,0.00);`$#,0.00" "02. Compras (Entrada)"
Add-Measure "% Flete sobre compra" "DIVIDE ( [Flete compras], SUM ( FactCompras[ImporteLinea] ) )" "0.00%" "02. Compras (Entrada)"
Add-Measure "Tasa de rechazo" "DIVIDE ( SUM ( FactCompras[CantidadRechazada] ), SUM ( FactCompras[CantidadRecibida] ) )" "0.00%" "02. Compras (Entrada)"

# 03. Dispersión temporal
Add-Measure "Desv. estándar lead time compras" "STDEVX.P ( FactCompras, FactCompras[DiasLeadTime] )" "0.00" "03. Dispersión Temporal"
Add-Measure "Retraso máximo (días)" "MAX ( FactCompras[DiasRetraso] )" "#,0" "03. Dispersión Temporal"

# 04. Inteligencia de tiempo
Add-Measure "Flete total mes anterior" "CALCULATE ( [Flete total], DATEADD ( DimFecha[Fecha], -1, MONTH ) )" "`$#,0.00;(`$#,0.00);`$#,0.00" "04. Inteligencia de Tiempo"
Add-Measure "Var. flete vs mes anterior %" @"
VAR _act = [Flete total]
VAR _ant = [Flete total mes anterior]
RETURN DIVIDE ( _act - _ant, _ant )
"@ "0.00%" "04. Inteligencia de Tiempo"
Add-Measure "Flete total acumulado año" "TOTALYTD ( [Flete total], DimFecha[Fecha] )" "`$#,0.00;(`$#,0.00);`$#,0.00" "04. Inteligencia de Tiempo"
Add-Measure "Pedidos por vencimiento" "CALCULATE ( [Pedidos], USERELATIONSHIP ( DimFecha[FechaKey], FactEnvios[FechaVencimientoKey] ) )" "#,0" "04. Inteligencia de Tiempo"

# 05. Inventario
Add-Measure "Stock total" "SUM ( FactInventario[Cantidad] )" "#,0" "05. Inventario"
Add-Measure "Productos bajo punto de reorden" @"
COUNTROWS (
    FILTER (
        VALUES ( DimProducto[ProductoKey] ),
        VAR _stock   = [Stock total]
        VAR _reorden = CALCULATE ( MAX ( DimProducto[PuntoReorden] ) )
        RETURN NOT ISBLANK ( _stock ) && _stock < _reorden
    )
)
"@ "#,0" "05. Inventario"
Add-Measure "Productos agotados con demanda" @"
COUNTROWS (
    FILTER (
        VALUES ( DimProducto[ProductoKey] ),
        VAR _stock = [Stock total]
        RETURN NOT ISBLANK ( _stock ) && _stock = 0 && [Unidades vendidas] > 0
    )
)
"@ "#,0" "05. Inventario"
Add-Measure "Stock vs demanda (x)" "DIVIDE ( [Stock total], [Unidades vendidas] )" "0.00" "05. Inventario"

# Auxiliar para formato condicional rojo de alerta en matriz/barras
Add-Measure "Color Alerta Retraso" 'IF ( [Días de retraso] > 0, "#DC2626", "#334155" )' "" "06. Formato Condicional"
Add-Measure "Fondo Alerta Retraso" 'IF ( [Días de retraso] > 0, "#FEE2E2", BLANK() )' "" "06. Formato Condicional"

$model.Tables.Add($tMed)

# --- Relaciones 1:N Unidireccionales (11 activas + 4 inactivas = 15) ---
function Add-Rel {
    param([string]$Name, $FromCol, $ToCol, [bool]$IsActive = $true)
    $rel = New-Object Microsoft.AnalysisServices.Tabular.SingleColumnRelationship
    $rel.Name = $Name
    $rel.FromColumn = $FromCol
    $rel.ToColumn = $ToCol
    $rel.FromCardinality = [Microsoft.AnalysisServices.Tabular.RelationshipEndCardinality]::Many
    $rel.ToCardinality = [Microsoft.AnalysisServices.Tabular.RelationshipEndCardinality]::One
    $rel.CrossFilteringBehavior = [Microsoft.AnalysisServices.Tabular.CrossFilteringBehavior]::OneDirection
    $rel.IsActive = $IsActive
    $model.Relationships.Add($rel)
}

# DimFecha -> FactEnvios (Activa: FechaEnvioKey; Inactivas: FechaPedidoKey, FechaVencimientoKey)
Add-Rel "Rel_Envios_FechaEnvio"       $tEnvios.Columns["FechaEnvioKey"]       $tFecha.Columns["FechaKey"] $true
Add-Rel "Rel_Envios_FechaPedido"      $tEnvios.Columns["FechaPedidoKey"]      $tFecha.Columns["FechaKey"] $false
Add-Rel "Rel_Envios_FechaVencimiento" $tEnvios.Columns["FechaVencimientoKey"] $tFecha.Columns["FechaKey"] $false

# DimFecha -> FactCompras (Activa: FechaEnvioKey; Inactivas: FechaPedidoKey, FechaVencimientoKey)
Add-Rel "Rel_Compras_FechaEnvio"       $tCompras.Columns["FechaEnvioKey"]       $tFecha.Columns["FechaKey"] $true
Add-Rel "Rel_Compras_FechaPedido"      $tCompras.Columns["FechaPedidoKey"]      $tFecha.Columns["FechaKey"] $false
Add-Rel "Rel_Compras_FechaVencimiento" $tCompras.Columns["FechaVencimientoKey"] $tFecha.Columns["FechaKey"] $false

# Otras dimensiones conformadas (todas activas, 1:N unidireccionales)
Add-Rel "Rel_Envios_Transportista"  $tEnvios.Columns["TransportistaKey"]  $tTrans.Columns["TransportistaKey"] $true
Add-Rel "Rel_Compras_Transportista" $tCompras.Columns["TransportistaKey"] $tTrans.Columns["TransportistaKey"] $true

Add-Rel "Rel_Envios_Geografia"  $tEnvios.Columns["GeografiaKey"]  $tGeo.Columns["GeografiaKey"] $true
Add-Rel "Rel_Compras_Geografia" $tCompras.Columns["GeografiaKey"] $tGeo.Columns["GeografiaKey"] $true

Add-Rel "Rel_Envios_Producto"     $tEnvios.Columns["ProductoKey"]  $tProd.Columns["ProductoKey"] $true
Add-Rel "Rel_Compras_Producto"    $tCompras.Columns["ProductoKey"] $tProd.Columns["ProductoKey"] $true
Add-Rel "Rel_Inventario_Producto" $tInv.Columns["ProductoKey"]     $tProd.Columns["ProductoKey"] $true

Add-Rel "Rel_Compras_Proveedor"    $tCompras.Columns["ProveedorKey"] $tProv.Columns["ProveedorKey"] $true
Add-Rel "Rel_Inventario_Ubicacion" $tInv.Columns["UbicacionKey"]     $tUbi.Columns["UbicacionKey"]  $true

# Serializar modelo semántico a TMDL
[Microsoft.AnalysisServices.Tabular.TmdlSerializer]::SerializeDatabaseToFolder($db, $smDefDir)
Write-Host "SemanticModel TMDL serializado en: $smDefDir"

# ==============================================================================
# 3. REPORTE PBIR — UNA SOLA PÁGINA 16:9: "Centro de control logístico"
#    Fondo gris muy claro (#F4F6F9), tarjetas blancas, rojo (#DC2626) solo alertas
# ==============================================================================
$repPlatform = @"
{
  "`$schema": "https://developer.microsoft.com/json-schemas/fabric/gitIntegration/platformProperties/2.0.0/schema.json",
  "metadata": {
    "type": "Report",
    "displayName": "$projName"
  },
  "config": {
    "version": "2.0",
    "logicalId": "d1060002-0002-4002-8002-000000000002"
  }
}
"@
[System.IO.File]::WriteAllText((Join-Path $repDir ".platform"), $repPlatform, $utf8NoBom)

$pbirJson = @"
{
  "`$schema": "https://developer.microsoft.com/json-schemas/fabric/item/report/definitionProperties/2.0.0/schema.json",
  "version": "4.0",
  "datasetReference": {
    "byPath": {
      "path": "../$projName.SemanticModel"
    }
  }
}
"@
[System.IO.File]::WriteAllText((Join-Path $repDir "definition.pbir"), $pbirJson, $utf8NoBom)

# Copiar tema base + metadatos de versión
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

function New-MeasureField($prop) {
    return @{
        field = @{
            Measure = @{
                Expression = @{ SourceRef = @{ Entity = "_Medidas" } }
                Property = $prop
            }
        }
        queryRef = "_Medidas.$prop"
        nativeQueryRef = $prop
    }
}

function New-CardContainer($title, $subtitle = "", $borderHex = "#E2E8F0") {
    $obj = @{
        background = @(
            @{
                properties = @{
                    show = @{ expr = @{ Literal = @{ Value = "true" } } }
                    color = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#FFFFFF'" } } } } }
                    transparency = @{ expr = @{ Literal = @{ Value = "0D" } } }
                }
            }
        )
        border = @(
            @{
                properties = @{
                    show = @{ expr = @{ Literal = @{ Value = "true" } } }
                    color = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'$borderHex'" } } } } }
                    radius = @{ expr = @{ Literal = @{ Value = "8D" } } }
                }
            }
        )
        title = @(
            @{
                properties = @{
                    show = @{ expr = @{ Literal = @{ Value = "true" } } }
                    text = @{ expr = @{ Literal = @{ Value = "'$($title -replace "'","''")'" } } }
                    fontColor = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#1E293B'" } } } } }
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
                    fontColor = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#64748B'" } } } } }
                }
            }
        )
    }
    return $obj
}

function New-VisualBase($name, $x, $y, $w, $h, $z, $visualObj, $filterConfig = $null) {
    $base = @{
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
    if ($filterConfig) {
        $base.filterConfig = $filterConfig
    }
    return $base
}

# Encabezado corporativo
function New-Header($name, $title, $subtitle, $x=24, $y=16, $w=952, $h=78, $z=0) {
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
                                            color = "#0F172A"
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
                                            fontSize = "10pt"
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
        visualContainerObjects = @{
            background = @(
                @{
                    properties = @{
                        show = @{ expr = @{ Literal = @{ Value = "true" } } }
                        color = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#FFFFFF'" } } } } }
                        transparency = @{ expr = @{ Literal = @{ Value = "0D" } } }
                    }
                }
            )
            border = @(
                @{
                    properties = @{
                        show = @{ expr = @{ Literal = @{ Value = "true" } } }
                        color = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#E2E8F0'" } } } } }
                        radius = @{ expr = @{ Literal = @{ Value = "8D" } } }
                    }
                }
            )
        }
        drillFilterOtherVisuals = $false
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

# Segmentador Dropdown
function New-Slicer($name, $entity, $prop, $label, $x, $y=16, $w=292, $h=78, $z=100) {
    $proj = New-ColField $entity $prop
    $proj.active = $true
    $v = @{
        visualType = "slicer"
        query = @{
            queryState = @{
                Values = @{ projections = @($proj) }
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
                        fontColor = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#334155'" } } } } }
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
        visualContainerObjects = @{
            background = @(
                @{
                    properties = @{
                        show = @{ expr = @{ Literal = @{ Value = "true" } } }
                        color = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#FFFFFF'" } } } } }
                        transparency = @{ expr = @{ Literal = @{ Value = "0D" } } }
                    }
                }
            )
            border = @(
                @{
                    properties = @{
                        show = @{ expr = @{ Literal = @{ Value = "true" } } }
                        color = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#E2E8F0'" } } } } }
                        radius = @{ expr = @{ Literal = @{ Value = "8D" } } }
                    }
                }
            )
        }
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

# Tarjeta KPI (con categoryLabels.show = false para evitar recorte; rojo solo en alertas)
function New-KpiCard($name, $measureName, $title, $x, $y=110, $w=300, $h=112, $z=200, $isAlert=$false, $displayUnits="1D") {
    $valueColor  = if ($isAlert) { "#DC2626" } else { "#0F172A" }
    $borderColor = if ($isAlert) { "#FCA5A5" } else { "#E2E8F0" }
    $labelProps = @{
        color = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'$valueColor'" } } } } }
        fontSize = @{ expr = @{ Literal = @{ Value = "22D" } } }
    }
    if ($displayUnits) {
        $labelProps.labelDisplayUnits = @{ expr = @{ Literal = @{ Value = $displayUnits } } }
    }
    $v = @{
        visualType = "card"
        query = @{
            queryState = @{
                Values = @{ projections = @( (New-MeasureField $measureName) ) }
            }
        }
        objects = @{
            labels = @(
                @{
                    properties = $labelProps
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
        visualContainerObjects = (New-CardContainer $title "" $borderColor)
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

# Fila 2 Izquierda: Columnas + Línea (Volumetría: Pedidos + Flete total por AnioMes)
function New-VolumetriaCombo($name, $x, $y, $w, $h, $z=301) {
    $catProj = New-ColField "DimFecha" "AnioMes"
    $catProj.active = $true
    $v = @{
        visualType = "lineClusteredColumnComboChart"
        query = @{
            queryState = @{
                Category = @{ projections = @($catProj) }
                Y  = @{ projections = @( (New-MeasureField "Pedidos") ) }
                Y2 = @{ projections = @( (New-MeasureField "Flete total") ) }
            }
            sortDefinition = @{
                sort = @(
                    @{
                        field = @{ Column = @{ Expression = @{ SourceRef = @{ Entity = "DimFecha" } }; Property = "AnioMes" } }
                        direction = "Ascending"
                    }
                )
            }
        }
        objects = @{
            dataPoint = @(
                @{
                    selector = @{ metadata = "_Medidas.Pedidos" }
                    properties = @{
                        fill = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#64748B'" } } } } }
                    }
                },
                @{
                    selector = @{ metadata = "_Medidas.Flete total" }
                    properties = @{
                        fill = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#0F172A'" } } } } }
                    }
                },
                @{
                    properties = @{
                        defaultColor = @{ solid = @{ color = @{ expr = @{ Literal = @{ Value = "'#64748B'" } } } } }
                    }
                }
            )
        }
        visualContainerObjects = (New-CardContainer "Volumetría Mensual: Pedidos Enviados vs Flete Total" "Evolución de despachos (barras) y costo logístico de flete asignado (línea) por Año-Mes")
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

# Fila 2 Derecha: Barras horizontales (Transportista x Días de retraso, resaltando OVERSEAS - DELUXE en rojo)
function New-TransportistaBarras($name, $x, $y, $w, $h, $z=302) {
    $catProj = New-ColField "DimTransportista" "Transportista"
    $catProj.active = $true
    $v = @{
        visualType = "clusteredBarChart"
        query = @{
            queryState = @{
                Category = @{ projections = @($catProj) }
                Y        = @{ projections = @( (New-MeasureField "Días de retraso") ) }
            }
            sortDefinition = @{
                sort = @(
                    @{
                        field = @{ Measure = @{ Expression = @{ SourceRef = @{ Entity = "_Medidas" } }; Property = "Días de retraso" } }
                        direction = "Descending"
                    }
                )
            }
        }
        objects = @{
            dataPoint = @(
                @{
                    properties = @{
                        fill = @{
                            solid = @{
                                color = @{
                                    expr = @{
                                        Measure = @{
                                            Expression = @{ SourceRef = @{ Entity = "_Medidas" } }
                                            Property = "Color Alerta Retraso"
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            )
            labels = @(
                @{
                    properties = @{
                        show = @{ expr = @{ Literal = @{ Value = "true" } } }
                    }
                }
            )
        }
        visualContainerObjects = (New-CardContainer "Días de Retraso Acumulados por Transportista" "Alerta roja: OVERSEAS - DELUXE concentra el 100% de los 379 días de retraso real en compras")
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

# Fila 3 Izquierda: Matriz Geográfica (Filas: Pais > Provincia; Columnas: Transportista; Valores: Días de retraso y Flete total)
function New-MatrizGeografica($name, $x, $y, $w, $h, $z=303) {
    $r1 = New-ColField "DimGeografia" "Pais";          $r1.active = $true
    $r2 = New-ColField "DimGeografia" "Provincia";     $r2.active = $true
    $c1 = New-ColField "DimTransportista" "Transportista"; $c1.active = $true
    $m1 = New-MeasureField "Días de retraso";          $m1.active = $true
    $m2 = New-MeasureField "Flete total";              $m2.active = $true

    $v = @{
        visualType = "pivotTable"
        query = @{
            queryState = @{
                Rows    = @{ projections = @($r1, $r2) }
                Columns = @{ projections = @($c1) }
                Values  = @{ projections = @($m1, $m2) }
            }
            sortDefinition = @{
                sort = @(
                    @{
                        field = @{ Measure = @{ Expression = @{ SourceRef = @{ Entity = "_Medidas" } }; Property = "Días de retraso" } }
                        direction = "Descending"
                    }
                )
            }
        }
        objects = @{
            values = @(
                @{
                    selector = @{ metadata = "_Medidas.Días de retraso" }
                    properties = @{
                        fontColor = @{
                            solid = @{
                                color = @{
                                    expr = @{
                                        Measure = @{
                                            Expression = @{ SourceRef = @{ Entity = "_Medidas" } }
                                            Property = "Color Alerta Retraso"
                                        }
                                    }
                                }
                            }
                        }
                        backColor = @{
                            solid = @{
                                color = @{
                                    expr = @{
                                        Measure = @{
                                            Expression = @{ SourceRef = @{ Entity = "_Medidas" } }
                                            Property = "Fondo Alerta Retraso"
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            )
        }
        visualContainerObjects = (New-CardContainer "Matriz Geográfica: Rutas (País > Provincia) × Transportista" "Cruce de días de retraso (alerta roja > 0) y flete total por corredor geográfico")
        drillFilterOtherVisuals = $true
    }
    return New-VisualBase $name $x $y $w $h $z $v
}

# Fila 3 Derecha: Tabla de Inventario Crítico (filtrada con Productos bajo punto de reorden >= 1)
function New-TablaInventario($name, $x, $y, $w, $h, $z=304) {
    $pProd = New-ColField "DimProducto" "Producto";       $pProd.active = $true
    $pStk  = New-MeasureField "Stock total";              $pStk.active = $true
    $pReo  = New-ColField "DimProducto" "PuntoReorden";   $pReo.active = $true
    $pDem  = New-MeasureField "Unidades vendidas";        $pDem.active = $true

    $v = @{
        visualType = "tableEx"
        query = @{
            queryState = @{
                Values = @{ projections = @($pProd, $pStk, $pReo, $pDem) }
            }
            sortDefinition = @{
                sort = @(
                    @{
                        field = @{ Measure = @{ Expression = @{ SourceRef = @{ Entity = "_Medidas" } }; Property = "Unidades vendidas" } }
                        direction = "Descending"
                    }
                )
            }
        }
        visualContainerObjects = (New-CardContainer "Productos Críticos bajo Punto de Reorden vs Demanda" "Filtrado a Productos bajo punto de reorden >= 1 (7 productos en riesgo de quiebre de stock)" "#FCA5A5")
        drillFilterOtherVisuals = $true
    }

    $filterCfg = @{
        filters = @(
            @{
                name = "FilterBajoReorden"
                field = @{
                    Measure = @{
                        Expression = @{ SourceRef = @{ Entity = "_Medidas" } }
                        Property = "Productos bajo punto de reorden"
                    }
                }
                type = "Advanced"
                filter = @{
                    Version = 2
                    From = @( @{ Name = "_"; Entity = "_Medidas"; Type = 0 } )
                    Where = @(
                        @{
                            Condition = @{
                                Comparison = @{
                                    ComparisonKind = 2
                                    Left = @{
                                        Measure = @{
                                            Expression = @{ SourceRef = @{ Source = "_" } }
                                            Property = "Productos bajo punto de reorden"
                                        }
                                    }
                                    Right = @{
                                        Literal = @{ Value = "1L" }
                                    }
                                }
                            }
                        }
                    )
                }
            }
        )
    }

    return New-VisualBase $name $x $y $w $h $z $v $filterCfg
}

# Escribir página única 16:9 (1920x1080)
$p1 = "30000000000000000001"
$pagesMeta = @{
    '$schema' = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/pagesMetadata/1.1.0/schema.json"
    pageOrder = @($p1)
    activePageName = $p1
}
New-Item -ItemType Directory -Path (Join-Path $repDefDir "pages") -Force | Out-Null
[System.IO.File]::WriteAllText((Join-Path $repDefDir "pages\pages.json"), ($pagesMeta | ConvertTo-Json -Depth 10), $utf8NoBom)

$pageDir = Join-Path $repDefDir "pages\$p1"
New-Item -ItemType Directory -Path $pageDir -Force | Out-Null

$pageObj = @{
    '$schema' = "https://developer.microsoft.com/json-schemas/fabric/item/report/definition/page/2.1.0/schema.json"
    name = $p1
    displayName = "Centro de control logístico"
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

# Layout 1920x1080 limpio:
# Superior (y=16, h=78): Header (24..976) + 3 Slicers (992, 1300, 1608; w=288 cada uno)
# Fila 1 (y=110, h=112): 6 tarjetas KPI (w=300, gap=14.4 => 24, 338, 652, 966, 1280, 1594; derecha termina en 1894)
# Fila 2 (y=238, h=392): Volumetría combo (x=24, w=1120) + Barras transportistas (x=1160, w=736)
# Fila 3 (y=646, h=410): Matriz geográfica (x=24, w=1010) + Tabla inventario crítico (x=1050, w=846)
$visuals = @(
    (New-Header "hdr_main" "Centro de Control Logístico — Inventarios y Envíos (DW_Logistica)" "Examen DSS Variante 2 | AdventureWorks2025 -> DESTROYER\TABULAR | Cumplimiento SLA, Retrasos Reales en Compras y Riesgo de Stock" 24 16 952 78 0),
    (New-Slicer "slc_anio"   "DimFecha"         "Anio"          "Año"              992  16 288 78 101),
    (New-Slicer "slc_trans"  "DimTransportista" "Transportista" "Transportista"    1296 16 292 78 102),
    (New-Slicer "slc_region" "DimGeografia"     "RegionVentas"  "Región de Ventas" 1604 16 292 78 103),

    (New-KpiCard "kpi_pedidos"    "Pedidos"                         "Pedidos"                   24   110 300 112 201 $false "1D"),
    (New-KpiCard "kpi_flete"      "Flete total"                     "Flete total"               338  110 300 112 202 $false "1D"),
    (New-KpiCard "kpi_sla"        "% Cumplimiento SLA"              "% Cumplimiento SLA"        652  110 300 112 203 $false "1D"),
    (New-KpiCard "kpi_penal"      "Penalización total"              "Penalización total"        966  110 300 112 204 $false "1D"),
    (New-KpiCard "kpi_oc_retraso" "OC retrasadas (fallos críticos)" "OC retrasadas (alerta)"    1280 110 300 112 205 $true  "1D"),
    (New-KpiCard "kpi_reorden"    "Productos bajo punto de reorden" "Productos bajo reorden"    1594 110 302 112 206 $true  "1D"),

    (New-VolumetriaCombo   "vis_volumetria" 24   238 1120 392 301),
    (New-TransportistaBarras "vis_barras"   1160 238 736  392 302),
    (New-MatrizGeografica  "vis_matriz"     24   646 1010 410 303),
    (New-TablaInventario   "vis_inventario" 1050 646 846  410 304)
)

foreach ($vis in $visuals) {
    $vDir = Join-Path $pageDir "visuals\$($vis.name)"
    New-Item -ItemType Directory -Path $vDir -Force | Out-Null
    [System.IO.File]::WriteAllText((Join-Path $vDir "visual.json"), ($vis | ConvertTo-Json -Depth 30), $utf8NoBom)
}

Write-Host "Proyecto Power BI (.pbip) DW_Logistica_CentroControl generado en: $rootDir"
