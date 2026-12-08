$ErrorActionPreference = "Stop"
$xlsxPath = "c:\Users\Matius\Desktop\Universidad\SSD\APE5_Tabular_AdventureWorksDW\salida\Analisis_Tabular_AdventureWorksDW.xlsx"
if (Test-Path $xlsxPath) { Remove-Item $xlsxPath -Force }

$excel = New-Object -ComObject Excel.Application
$excel.Visible = $true
$excel.DisplayAlerts = $false
$excel.WindowState = -4137 # xlMaximized

$wb = $excel.Workbooks.Add()
$ws = $wb.Worksheets.Item(1)
$ws.Name = "Analisis_Tabular"
$excel.ActiveWindow.DisplayGridlines = $false

# Banner ejecutivo
$ws.Range("A1:P2").Merge()
$ws.Range("A1").Value2 = "ANÁLISIS OLAP TABULAR EN VIVO — AdventureWorksDW2025 (Instancia: DESTROYER\TABULAR | Modelo: APE5_Tabular_AdventureWorksDW)"
$ws.Range("A1").Font.Name = "Calibri"
$ws.Range("A1").Font.Size = 14
$ws.Range("A1").Font.Bold = $true
$ws.Range("A1").Font.Color = 0xFFFFFF
$ws.Range("A1:P2").Interior.Color = 0x5D361B # BGR for #1B365D (Navy)
$ws.Range("A1").HorizontalAlignment = -4108 # xlCenter
$ws.Range("A1").VerticalAlignment = -4108

# Conexion OLAP directa a SSAS Tabular (DESTROYER\TABULAR -> APE5_Tabular_AdventureWorksDW)
$connStr = "OLEDB;Provider=MSOLAP;Integrated Security=SSPI;Persist Security Info=True;Initial Catalog=APE5_Tabular_AdventureWorksDW;Data Source=DESTROYER\TABULAR;MDX Compatibility=1;Safety Options=2;MDX Missing Member Mode=Error;Update Isolation Level=2"
$conn = $wb.Connections.Add2(
    "SSAS_Tabular_AdventureWorksDW",
    "Conexión en vivo al modelo tabular SSAS APE5_Tabular_AdventureWorksDW en DESTROYER\TABULAR",
    $connStr,
    "Model",
    1 # xlCmdCube
)

# =========================================================================
# TABLA DINAMICA 1: Ventas, Costo, Utilidad, Margen %, Ordenes y YoY por Anio
# =========================================================================
$ws.Range("A3").Value2 = "1. Resumen Financiero Anual e Inteligencia de Tiempo (YoY)"
$ws.Range("A3").Font.Bold = $true
$ws.Range("A3").Font.Size = 11
$ws.Range("A3").Font.Color = 0x1B158B # UTA Crimson BGR

$pc1 = $wb.PivotCaches().Create(2, $conn) # xlExternal = 2
$pt1 = $pc1.CreatePivotTable($ws.Range("A4"), "PT_Resumen_Anual")
$pt1.TableStyle2 = "PivotStyleMedium9"

$cfAnio = $pt1.CubeFields.Item("[DimDate].[Anio]")
$cfAnio.Orientation = 1 # xlRowField
$cfAnio.Position = 1

foreach ($m in @(
    "[Measures].[Ventas Totales]",
    "[Measures].[Costo Total]",
    "[Measures].[Utilidad Bruta]",
    "[Measures].[Margen Bruto %]",
    "[Measures].[Total Ordenes]",
    "[Measures].[Crecimiento YoY %]"
)) {
    $pt1.AddDataField($pt1.CubeFields.Item($m)) | Out-Null
}

# =========================================================================
# TABLA DINAMICA 2: Desempeno Comercial por Pais / Territorio
# =========================================================================
$ws.Range("A14").Value2 = "2. Desempeño Comercial por País (Jerarquía Geografia_Ventas)"
$ws.Range("A14").Font.Bold = $true
$ws.Range("A14").Font.Size = 11
$ws.Range("A14").Font.Color = 0x1B158B

$pc2 = $wb.PivotCaches().Create(2, $conn)
$pt2 = $pc2.CreatePivotTable($ws.Range("A15"), "PT_Ventas_Pais")
$pt2.TableStyle2 = "PivotStyleMedium2"

$cfPais = $pt2.CubeFields.Item("[DimSalesTerritory].[Pais]")
$cfPais.Orientation = 1 # xlRowField
$cfPais.Position = 1

foreach ($m in @(
    "[Measures].[Ventas Totales]",
    "[Measures].[Utilidad Bruta]",
    "[Measures].[Margen Bruto %]",
    "[Measures].[Unidades Vendidas]",
    "[Measures].[Clientes Activos]"
)) {
    $pt2.AddDataField($pt2.CubeFields.Item($m)) | Out-Null
}

# =========================================================================
# TABLA DINAMICA 3: Resumen por Categoria de Producto (para Grafico y Analisis)
# =========================================================================
$ws.Range("A26").Value2 = "3. Rentabilidad por Categoría de Producto (DimProduct)"
$ws.Range("A26").Font.Bold = $true
$ws.Range("A26").Font.Size = 11
$ws.Range("A26").Font.Color = 0x1B158B

$pc3 = $wb.PivotCaches().Create(2, $conn)
$pt3 = $pc3.CreatePivotTable($ws.Range("A27"), "PT_Ventas_Categoria")
$pt3.TableStyle2 = "PivotStyleMedium6"

$cfCat = $pt3.CubeFields.Item("[DimProduct].[Categoria]")
$cfCat.Orientation = 1
$cfCat.Position = 1

foreach ($m in @(
    "[Measures].[Ventas Totales]",
    "[Measures].[Utilidad Bruta]",
    "[Measures].[Margen Bruto %]",
    "[Measures].[Unidades Vendidas]"
)) {
    $pt3.AddDataField($pt3.CubeFields.Item($m)) | Out-Null
}

# Ajustar ancho de columnas
$ws.Columns.Item("A:G").AutoFit() | Out-Null

# =========================================================================
# GRAFICO DINAMICO 1: Ventas Totales y Utilidad Bruta por Anio
# =========================================================================
$wsData = $wb.Worksheets.Add([System.Reflection.Missing]::Value, $ws)
$wsData.Name = "Soporte_Graficos"
$pcChart1 = $wb.PivotCaches().Create(2, $conn)
$ptC1 = $pcChart1.CreatePivotTable($wsData.Range("A1"), "PT_Chart_Anio")
$ptC1.CubeFields.Item("[DimDate].[Anio]").Orientation = 1
$ptC1.AddDataField($ptC1.CubeFields.Item("[Measures].[Ventas Totales]")) | Out-Null
$ptC1.AddDataField($ptC1.CubeFields.Item("[Measures].[Utilidad Bruta]")) | Out-Null

$wsData.Activate()
$wsData.Range("A2").Select() | Out-Null
$shape1 = $wsData.Shapes.AddChart2(201, 51) # xlColumnClustered = 51
$chart1 = $shape1.Chart
$chart1.HasTitle = $true
$chart1.ChartTitle.Text = "Ventas Totales y Utilidad Bruta por Año (SSAS Tabular)"
$chart1.ChartTitle.Font.Size = 11
$chart1.ChartTitle.Font.Bold = $true
$chart1.Legend.Position = -4107 # xlBottom
$chart1 = $chart1.Location(2, $ws.Name) # Move to Analisis_Tabular
$chart1.Parent.Left = $ws.Range("I4").Left
$chart1.Parent.Top = $ws.Range("I4").Top
$chart1.Parent.Width = 440
$chart1.Parent.Height = 225

# =========================================================================
# GRAFICO DINAMICO 2: Ventas Totales por Pais (Barras Horizontales)
# =========================================================================
$wsData.Activate()
$pcChart2 = $wb.PivotCaches().Create(2, $conn)
$ptC2 = $pcChart2.CreatePivotTable($wsData.Range("A15"), "PT_Chart_Pais")
$ptC2.CubeFields.Item("[DimSalesTerritory].[Pais]").Orientation = 1
$ptC2.AddDataField($ptC2.CubeFields.Item("[Measures].[Ventas Totales]")) | Out-Null

$wsData.Range("A16").Select() | Out-Null
$shape2 = $wsData.Shapes.AddChart2(216, 57) # xlBarClustered = 57
$chart2 = $shape2.Chart
$chart2.HasTitle = $true
$chart2.ChartTitle.Text = "Ventas Totales por País (DESTROYER\TABULAR)"
$chart2.ChartTitle.Font.Size = 11
$chart2.ChartTitle.Font.Bold = $true
$chart2.HasLegend = $false
$chart2 = $chart2.Location(2, $ws.Name)
$chart2.Parent.Left = $ws.Range("I4").Left
$chart2.Parent.Top = $ws.Range("I17").Top
$chart2.Parent.Width = 440
$chart2.Parent.Height = 230

# =========================================================================
# SEGMENTACION DE DATOS (SLICER) EN VIVO POR CATEGORIA DE PRODUCTO
# =========================================================================
$ws.Activate()
try {
    $sc = $wb.SlicerCaches.Add2($pt1, "[DimProduct].[Categoria]")
    $slicer = $sc.Slicers.Add($ws, [System.Reflection.Missing]::Value, "Slicer_Categoria", "Categoría de Producto", $ws.Range("I4").Top, $ws.Range("I4").Left + 455, 160, 150)
} catch {
    Write-Warning "Slicer optional notice: $($_.Exception.Message)"
}

# Ajustar columnas y zoom limpio para vista completa sin solapamiento
$ws.Columns.Item("A:G").AutoFit() | Out-Null
$ws.Columns.Item("H").ColumnWidth = 2.5
$ws.Activate()
$excel.ActiveWindow.Zoom = 85
$ws.Range("A5").Select() | Out-Null
$wb.ShowPivotTableFieldList = $true

# Guardar libro conectado
$wb.SaveAs($xlsxPath, 51) # xlOpenXMLWorkbook
Write-Host "Excel conectado y guardado exitosamente en: $xlsxPath"
