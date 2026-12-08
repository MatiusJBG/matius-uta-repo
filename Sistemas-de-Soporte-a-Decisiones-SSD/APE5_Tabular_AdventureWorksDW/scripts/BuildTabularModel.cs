using System;
using System.IO;
using System.Text;
using Microsoft.AnalysisServices.Tabular;

namespace BuildTabularModel
{
    class Program
    {
        static void Main(string[] args)
        {
            string baseDir = @"c:\Users\Matius\Desktop\Universidad\SSD\APE5_Tabular_AdventureWorksDW";
            string projDir = Path.Combine(baseDir, "APE5_Tabular_AdventureWorksDW");
            Directory.CreateDirectory(projDir);

            string ssasServer = @"DESTROYER\TABULAR";
            string dbName = "APE5_Tabular_AdventureWorksDW";

            Console.WriteLine("Construyendo Modelo Tabular SSAS: " + dbName);

            Database db = new Database
            {
                Name = dbName,
                ID = dbName,
                CompatibilityLevel = 1600,
                Model = new Model
                {
                    Name = "Model",
                    Culture = "es-EC"
                }
            };

            Model model = db.Model;

            // =========================================================================
            // 1. DATA SOURCE (SQL Server DESTROYER\TABULAR -> AdventureWorksDW2025)
            // =========================================================================
            ProviderDataSource ds = new ProviderDataSource
            {
                Name = "SQL_DESTROYER_TABULAR_AdventureWorksDW2025",
                Description = "Conexion a SQL Server instancia DESTROYER\\TABULAR, base AdventureWorksDW2025",
                ConnectionString = @"Provider=SQLOLEDB;Data Source=DESTROYER\TABULAR;Initial Catalog=AdventureWorksDW2025;Integrated Security=SSPI;Persist Security Info=false",
                ImpersonationMode = ImpersonationMode.ImpersonateServiceAccount
            };
            model.DataSources.Add(ds);

            // =========================================================================
            // 2. TABLA: DimDate (Dimension Calendario con Jerarquia y Ordenacion)
            // =========================================================================
            Table tDate = AddTable(model, "DimDate", ds,
                "SELECT DateKey, FullDateAlternateKey, CalendarYear AS Anio, " +
                "CONCAT('T', CalendarQuarter) AS Trimestre, CalendarQuarter, " +
                "EnglishMonthName AS Mes, MonthNumberOfYear, EnglishDayNameOfWeek AS DiaSemana " +
                "FROM dbo.DimDate WHERE CalendarYear BETWEEN 2010 AND 2014;");
            tDate.DataCategory = "Time";

            DataColumn cDateKey = AddCol(tDate, "DateKey", "DateKey", DataType.Int64, isKey: false, isHidden: true, summarize: AggregateFunction.None);
            DataColumn cFullDate = AddCol(tDate, "FullDateAlternateKey", "FullDateAlternateKey", DataType.DateTime, format: "yyyy-MM-dd", isKey: true);
            DataColumn cAnio = AddCol(tDate, "Anio", "Anio", DataType.Int64, format: "0", summarize: AggregateFunction.None);
            DataColumn cTrim = AddCol(tDate, "Trimestre", "Trimestre", DataType.String);
            DataColumn cQtrNum = AddCol(tDate, "CalendarQuarter", "CalendarQuarter", DataType.Int64, isHidden: true, summarize: AggregateFunction.None);
            DataColumn cMes = AddCol(tDate, "Mes", "Mes", DataType.String);
            DataColumn cMesNum = AddCol(tDate, "MonthNumberOfYear", "MonthNumberOfYear", DataType.Int64, isHidden: true, summarize: AggregateFunction.None);
            AddCol(tDate, "DiaSemana", "DiaSemana", DataType.String);

            cMes.SortByColumn = cMesNum;
            cTrim.SortByColumn = cQtrNum;

            Hierarchy hCal = new Hierarchy { Name = "Calendario" };
            hCal.Levels.Add(new Level { Name = "Anio", Ordinal = 0, Column = cAnio });
            hCal.Levels.Add(new Level { Name = "Trimestre", Ordinal = 1, Column = cTrim });
            hCal.Levels.Add(new Level { Name = "Mes", Ordinal = 2, Column = cMes });
            hCal.Levels.Add(new Level { Name = "Fecha", Ordinal = 3, Column = cFullDate });
            tDate.Hierarchies.Add(hCal);

            // =========================================================================
            // 3. TABLA: DimProduct (Enriquecida con Categoria y Subcategoria)
            // =========================================================================
            Table tProd = AddTable(model, "DimProduct", ds,
                "SELECT p.ProductKey, p.ProductAlternateKey AS CodigoProducto, " +
                "p.EnglishProductName AS Producto, " +
                "COALESCE(c.EnglishProductCategoryName, 'Sin Categoria') AS Categoria, " +
                "COALESCE(sc.EnglishProductSubcategoryName, 'Sin Subcategoria') AS Subcategoria, " +
                "COALESCE(p.Color, 'N/A') AS Color, " +
                "CAST(COALESCE(p.StandardCost, 0) AS DECIMAL(18,4)) AS CostoEstandar, " +
                "CAST(COALESCE(p.ListPrice, 0) AS DECIMAL(18,4)) AS PrecioLista " +
                "FROM dbo.DimProduct p " +
                "LEFT JOIN dbo.DimProductSubcategory sc ON p.ProductSubcategoryKey = sc.ProductSubcategoryKey " +
                "LEFT JOIN dbo.DimProductCategory c ON sc.ProductCategoryKey = c.ProductCategoryKey;");

            DataColumn cProdKey = AddCol(tProd, "ProductKey", "ProductKey", DataType.Int64, isKey: true, isHidden: true, summarize: AggregateFunction.None);
            AddCol(tProd, "CodigoProducto", "CodigoProducto", DataType.String);
            DataColumn cProdName = AddCol(tProd, "Producto", "Producto", DataType.String);
            DataColumn cCat = AddCol(tProd, "Categoria", "Categoria", DataType.String);
            DataColumn cSubcat = AddCol(tProd, "Subcategoria", "Subcategoria", DataType.String);
            AddCol(tProd, "Color", "Color", DataType.String);
            AddCol(tProd, "CostoEstandar", "CostoEstandar", DataType.Decimal, format: "$#,0.00;($#,0.00);$#,0.00");
            AddCol(tProd, "PrecioLista", "PrecioLista", DataType.Decimal, format: "$#,0.00;($#,0.00);$#,0.00");

            // Columna calculada DAX en DimProduct
            tProd.Columns.Add(new CalculatedColumn
            {
                Name = "MargenUnitario",
                DataType = DataType.Decimal,
                Expression = "DimProduct[PrecioLista] - DimProduct[CostoEstandar]",
                FormatString = "$#,0.00;($#,0.00);$#,0.00"
            });
            tProd.Columns.Add(new CalculatedColumn
            {
                Name = "SegmentoPrecio",
                DataType = DataType.String,
                Expression = "IF(DimProduct[PrecioLista] >= 1000, \"Premium\", IF(DimProduct[PrecioLista] >= 100, \"Intermedio\", \"Basico\"))"
            });

            Hierarchy hProd = new Hierarchy { Name = "Jerarquia_Producto" };
            hProd.Levels.Add(new Level { Name = "Categoria", Ordinal = 0, Column = cCat });
            hProd.Levels.Add(new Level { Name = "Subcategoria", Ordinal = 1, Column = cSubcat });
            hProd.Levels.Add(new Level { Name = "Producto", Ordinal = 2, Column = cProdName });
            tProd.Hierarchies.Add(hProd);

            // =========================================================================
            // 4. TABLA: DimCustomer (Enriquecida con Geografia y SegmentoIngreso)
            // =========================================================================
            Table tCust = AddTable(model, "DimCustomer", ds,
                "SELECT c.CustomerKey, " +
                "LTRIM(RTRIM(CONCAT(c.FirstName, ' ', COALESCE(c.MiddleName + ' ', ''), c.LastName))) AS NombreCliente, " +
                "CASE c.Gender WHEN 'M' THEN 'Masculino' WHEN 'F' THEN 'Femenino' ELSE 'No Especificado' END AS Genero, " +
                "COALESCE(c.EnglishEducation, 'No Especificado') AS Educacion, " +
                "COALESCE(c.EnglishOccupation, 'No Especificado') AS Ocupacion, " +
                "COALESCE(g.City, 'Desconocida') AS Ciudad, " +
                "COALESCE(g.EnglishCountryRegionName, 'Desconocido') AS Pais, " +
                "CAST(COALESCE(c.YearlyIncome, 0) AS DECIMAL(18,2)) AS IngresoAnual " +
                "FROM dbo.DimCustomer c " +
                "LEFT JOIN dbo.DimGeography g ON c.GeographyKey = g.GeographyKey;");

            DataColumn cCustKey = AddCol(tCust, "CustomerKey", "CustomerKey", DataType.Int64, isKey: true, isHidden: true, summarize: AggregateFunction.None);
            AddCol(tCust, "NombreCliente", "NombreCliente", DataType.String);
            AddCol(tCust, "Genero", "Genero", DataType.String);
            AddCol(tCust, "Educacion", "Educacion", DataType.String);
            AddCol(tCust, "Ocupacion", "Ocupacion", DataType.String);
            AddCol(tCust, "Ciudad", "Ciudad", DataType.String);
            AddCol(tCust, "Pais", "Pais", DataType.String);
            AddCol(tCust, "IngresoAnual", "IngresoAnual", DataType.Decimal, format: "$#,0.00;($#,0.00);$#,0.00");

            tCust.Columns.Add(new CalculatedColumn
            {
                Name = "SegmentoIngreso",
                DataType = DataType.String,
                Expression = "IF(DimCustomer[IngresoAnual] >= 80000, \"Alto\", IF(DimCustomer[IngresoAnual] >= 40000, \"Medio\", \"Estandar\"))"
            });

            // =========================================================================
            // 5. TABLA: DimSalesTerritory (Jerarquia Geografia_Ventas)
            // =========================================================================
            Table tTerr = AddTable(model, "DimSalesTerritory", ds,
                "SELECT SalesTerritoryKey, SalesTerritoryGroup AS Grupo, " +
                "SalesTerritoryCountry AS Pais, SalesTerritoryRegion AS Region " +
                "FROM dbo.DimSalesTerritory;");

            DataColumn cTerrKey = AddCol(tTerr, "SalesTerritoryKey", "SalesTerritoryKey", DataType.Int64, isKey: true, isHidden: true, summarize: AggregateFunction.None);
            DataColumn cGrupo = AddCol(tTerr, "Grupo", "Grupo", DataType.String);
            DataColumn cPaisT = AddCol(tTerr, "Pais", "Pais", DataType.String);
            DataColumn cReg = AddCol(tTerr, "Region", "Region", DataType.String);

            Hierarchy hGeo = new Hierarchy { Name = "Geografia_Ventas" };
            hGeo.Levels.Add(new Level { Name = "Grupo", Ordinal = 0, Column = cGrupo });
            hGeo.Levels.Add(new Level { Name = "Pais", Ordinal = 1, Column = cPaisT });
            hGeo.Levels.Add(new Level { Name = "Region", Ordinal = 2, Column = cReg });
            tTerr.Hierarchies.Add(hGeo);

            // =========================================================================
            // 6. TABLA: DimPromotion
            // =========================================================================
            Table tPromo = AddTable(model, "DimPromotion", ds,
                "SELECT PromotionKey, EnglishPromotionName AS Promocion, " +
                "EnglishPromotionType AS TipoPromocion, EnglishPromotionCategory AS CategoriaPromocion, " +
                "CAST(COALESCE(DiscountPct, 0) AS FLOAT) AS PorcentajeDescuento " +
                "FROM dbo.DimPromotion;");

            DataColumn cPromoKey = AddCol(tPromo, "PromotionKey", "PromotionKey", DataType.Int64, isKey: true, isHidden: true, summarize: AggregateFunction.None);
            AddCol(tPromo, "Promocion", "Promocion", DataType.String);
            AddCol(tPromo, "TipoPromocion", "TipoPromocion", DataType.String);
            AddCol(tPromo, "CategoriaPromocion", "CategoriaPromocion", DataType.String);
            AddCol(tPromo, "PorcentajeDescuento", "PorcentajeDescuento", DataType.Double, format: "0.00%");

            // =========================================================================
            // 7. TABLA DE HECHOS: FactInternetSales (60,398 filas + Columnas Formateadas + Medidas DAX)
            // =========================================================================
            Table tFact = AddTable(model, "FactInternetSales", ds,
                "SELECT SalesOrderNumber, SalesOrderLineNumber, OrderDateKey, ProductKey, CustomerKey, " +
                "SalesTerritoryKey, PromotionKey, OrderDate, DueDate, ShipDate, OrderQuantity, " +
                "CAST(UnitPrice AS DECIMAL(18,4)) AS UnitPrice, " +
                "CAST(SalesAmount AS DECIMAL(18,4)) AS SalesAmount, " +
                "CAST(TotalProductCost AS DECIMAL(18,4)) AS TotalProductCost, " +
                "CAST(TaxAmt AS DECIMAL(18,4)) AS TaxAmt, " +
                "CAST(Freight AS DECIMAL(18,4)) AS Freight " +
                "FROM dbo.FactInternetSales;");

            AddCol(tFact, "SalesOrderNumber", "SalesOrderNumber", DataType.String);
            AddCol(tFact, "SalesOrderLineNumber", "SalesOrderLineNumber", DataType.Int64, isHidden: true, summarize: AggregateFunction.None);
            DataColumn fDateKey = AddCol(tFact, "OrderDateKey", "OrderDateKey", DataType.Int64, isHidden: true, summarize: AggregateFunction.None);
            DataColumn fProdKey = AddCol(tFact, "ProductKey", "ProductKey", DataType.Int64, isHidden: true, summarize: AggregateFunction.None);
            DataColumn fCustKey = AddCol(tFact, "CustomerKey", "CustomerKey", DataType.Int64, isHidden: true, summarize: AggregateFunction.None);
            DataColumn fTerrKey = AddCol(tFact, "SalesTerritoryKey", "SalesTerritoryKey", DataType.Int64, isHidden: true, summarize: AggregateFunction.None);
            DataColumn fPromoKey = AddCol(tFact, "PromotionKey", "PromotionKey", DataType.Int64, isHidden: true, summarize: AggregateFunction.None);

            AddCol(tFact, "OrderDate", "OrderDate", DataType.DateTime, format: "yyyy-MM-dd");
            AddCol(tFact, "DueDate", "DueDate", DataType.DateTime, format: "yyyy-MM-dd");
            AddCol(tFact, "ShipDate", "ShipDate", DataType.DateTime, format: "yyyy-MM-dd");
            AddCol(tFact, "OrderQuantity", "OrderQuantity", DataType.Int64, format: "#,0");
            AddCol(tFact, "UnitPrice", "UnitPrice", DataType.Decimal, format: "$#,0.00;($#,0.00);$#,0.00");
            AddCol(tFact, "SalesAmount", "SalesAmount", DataType.Decimal, format: "$#,0.00;($#,0.00);$#,0.00");
            AddCol(tFact, "TotalProductCost", "TotalProductCost", DataType.Decimal, format: "$#,0.00;($#,0.00);$#,0.00");
            AddCol(tFact, "TaxAmt", "TaxAmt", DataType.Decimal, format: "$#,0.00;($#,0.00);$#,0.00");
            AddCol(tFact, "Freight", "Freight", DataType.Decimal, format: "$#,0.00;($#,0.00);$#,0.00");

            // Columna calculada DAX en FactInternetSales
            tFact.Columns.Add(new CalculatedColumn
            {
                Name = "UtilidadLinea",
                DataType = DataType.Decimal,
                Expression = "FactInternetSales[SalesAmount] - FactInternetSales[TotalProductCost]",
                FormatString = "$#,0.00;($#,0.00);$#,0.00"
            });

            // =========================================================================
            // 8. MEDIDAS DAX EN FactInternetSales
            // =========================================================================
            AddMeasure(tFact, "Ventas Totales", "SUM(FactInternetSales[SalesAmount])", "$#,0.00;($#,0.00);$#,0.00", "Indicadores Financieros");
            AddMeasure(tFact, "Costo Total", "SUM(FactInternetSales[TotalProductCost])", "$#,0.00;($#,0.00);$#,0.00", "Indicadores Financieros");
            AddMeasure(tFact, "Utilidad Bruta", "[Ventas Totales] - [Costo Total]", "$#,0.00;($#,0.00);$#,0.00", "Indicadores Financieros");
            AddMeasure(tFact, "Margen Bruto %", "DIVIDE([Utilidad Bruta], [Ventas Totales], 0)", "0.00%", "Indicadores Financieros");
            AddMeasure(tFact, "Impuestos Totales", "SUM(FactInternetSales[TaxAmt])", "$#,0.00;($#,0.00);$#,0.00", "Indicadores Financieros");
            AddMeasure(tFact, "Flete Total", "SUM(FactInternetSales[Freight])", "$#,0.00;($#,0.00);$#,0.00", "Indicadores Financieros");
            AddMeasure(tFact, "Unidades Vendidas", "SUM(FactInternetSales[OrderQuantity])", "#,0", "Indicadores Operativos");
            AddMeasure(tFact, "Total Ordenes", "DISTINCTCOUNT(FactInternetSales[SalesOrderNumber])", "#,0", "Indicadores Operativos");
            AddMeasure(tFact, "Ticket Promedio", "DIVIDE([Ventas Totales], [Total Ordenes], 0)", "$#,0.00;($#,0.00);$#,0.00", "Indicadores Operativos");
            AddMeasure(tFact, "Clientes Activos", "DISTINCTCOUNT(FactInternetSales[CustomerKey])", "#,0", "Indicadores Operativos");
            AddMeasure(tFact, "Ventas Anio Anterior", "CALCULATE([Ventas Totales], SAMEPERIODLASTYEAR(DimDate[FullDateAlternateKey]))", "$#,0.00;($#,0.00);$#,0.00", "Inteligencia de Tiempo");
            AddMeasure(tFact, "Crecimiento YoY %", "VAR Prev = [Ventas Anio Anterior]\nRETURN IF(NOT ISBLANK(Prev), DIVIDE([Ventas Totales] - Prev, Prev, 0))", "0.00%", "Inteligencia de Tiempo");

            // =========================================================================
            // 9. RELACIONES DEL MODELO ESTRELLA (1:N UNIDIRECCIONALES)
            // =========================================================================
            AddRelationship(model, "Rel_Fact_DimDate", fDateKey, cDateKey);
            AddRelationship(model, "Rel_Fact_DimProduct", fProdKey, cProdKey);
            AddRelationship(model, "Rel_Fact_DimCustomer", fCustKey, cCustKey);
            AddRelationship(model, "Rel_Fact_DimSalesTerritory", fTerrKey, cTerrKey);
            AddRelationship(model, "Rel_Fact_DimPromotion", fPromoKey, cPromoKey);

            // =========================================================================
            // 10. SERIALIZAR Model.bim Y ARCHIVOS DE PROYECTO VISUAL STUDIO 2026
            // =========================================================================
            string bimJson = JsonSerializer.SerializeDatabase(db);
            File.WriteAllText(Path.Combine(projDir, "Model.bim"), bimJson, new UTF8Encoding(false));
            WriteVsTabularProjectFiles(baseDir, projDir, ssasServer, dbName);
            Console.WriteLine("Archivos de proyecto Tabular generados en: " + projDir);

            // =========================================================================
            // 11. DESPLEGAR Y PROCESAR EN VIVO EN DESTROYER\TABULAR (MSOLAP$TABULAR)
            // =========================================================================
            Console.WriteLine("Conectando a SSAS Tabular: " + ssasServer);
            using (Server srv = new Server())
            {
                srv.Connect("Data Source=" + ssasServer);
                if (srv.Databases.ContainsName(dbName))
                {
                    Console.WriteLine("Eliminando version previa de " + dbName + "...");
                    srv.Databases[dbName].Drop();
                }

                // Deserializar copia limpia para el servidor
                Database srvDb = JsonSerializer.DeserializeDatabase(bimJson);
                srv.Databases.Add(srvDb);
                srvDb.Update(Microsoft.AnalysisServices.UpdateOptions.ExpandFull);
                Console.WriteLine("Modelo desplegado. Ejecutando RefreshType.Full...");

                srvDb.Model.RequestRefresh(RefreshType.Full);
                srvDb.Model.SaveChanges();
                Console.WriteLine("Procesamiento Full completado exitosamente en " + ssasServer + "!");

                foreach (Table t in srvDb.Model.Tables)
                {
                    Console.WriteLine("  Tabla: " + t.Name + " | Columnas: " + t.Columns.Count + " | Medidas: " + t.Measures.Count);
                }
                srv.Disconnect();
            }
        }

        static Table AddTable(Model model, string name, ProviderDataSource ds, string sqlQuery)
        {
            Table t = new Table { Name = name };
            t.Partitions.Add(new Partition
            {
                Name = name,
                Mode = ModeType.Import,
                Source = new QueryPartitionSource
                {
                    DataSource = ds,
                    Query = sqlQuery
                }
            });
            model.Tables.Add(t);
            return t;
        }

        static DataColumn AddCol(
            Table t, string name, string sourceCol, DataType dt,
            string format = null, bool isKey = false, bool isHidden = false,
            AggregateFunction summarize = AggregateFunction.Default)
        {
            DataColumn col = new DataColumn
            {
                Name = name,
                SourceColumn = sourceCol,
                DataType = dt,
                IsKey = isKey,
                IsHidden = isHidden,
                SummarizeBy = summarize
            };
            if (!string.IsNullOrEmpty(format))
                col.FormatString = format;
            t.Columns.Add(col);
            return col;
        }

        static void AddMeasure(Table t, string name, string dax, string format, string displayFolder)
        {
            t.Measures.Add(new Measure
            {
                Name = name,
                Expression = dax,
                FormatString = format,
                DisplayFolder = displayFolder
            });
        }

        static void AddRelationship(Model model, string name, Column fromCol, Column toCol)
        {
            model.Relationships.Add(new SingleColumnRelationship
            {
                Name = name,
                FromColumn = fromCol,
                ToColumn = toCol,
                FromCardinality = RelationshipEndCardinality.Many,
                ToCardinality = RelationshipEndCardinality.One,
                CrossFilteringBehavior = CrossFilteringBehavior.OneDirection,
                IsActive = true
            });
        }

        static void WriteVsTabularProjectFiles(string baseDir, string projDir, string ssasServer, string dbName)
        {
            string projGuid = "{" + Guid.NewGuid().ToString().ToUpper() + "}";

            // 1) .slnx (Visual Studio 2026)
            string slnx =
@"<Solution>
  <Configurations>
    <BuildType Name=""Development"" />
    <Platform Name=""Default"" />
  </Configurations>
  <Project Path=""APE5_Tabular_AdventureWorksDW/APE5_Tabular_AdventureWorksDW.smproj"" Type=""2456bd12-ecf7-4988-a4a6-67d49173f565"">
    <Deploy />
  </Project>
</Solution>
";
            File.WriteAllText(Path.Combine(baseDir, "APE5_Tabular_AdventureWorksDW.slnx"), slnx, new UTF8Encoding(false));

            // 2) .smproj (formato oficial VS 2026 SSAS Tabular)
            string smproj =
@"<Project ToolsVersion=""4.0"" DefaultTargets=""Build"" xmlns=""http://schemas.microsoft.com/developer/msbuild/2003"">
  <PropertyGroup>
    <Configuration Condition="" '$(Configuration)' == '' "">Development</Configuration>
    <SchemaVersion>2.0</SchemaVersion>
    <ProjectGuid>" + projGuid + @"</ProjectGuid>
    <OutputType>Exe</OutputType>
    <RootNamespace>APE5_Tabular_AdventureWorksDW</RootNamespace>
    <AssemblyName>APE5_Tabular_AdventureWorksDW</AssemblyName>
    <EnableUnmanagedDebugging>false</EnableUnmanagedDebugging>
    <OutputPath>bin\</OutputPath>
    <DeploymentServerName>" + ssasServer + @"</DeploymentServerName>
    <DeploymentServerEdition>Developer</DeploymentServerEdition>
    <DeploymentServerVersion>Version_17_0</DeploymentServerVersion>
    <DeploymentServerDatabase>" + dbName + @"</DeploymentServerDatabase>
    <DeploymentServerCubeName>Model</DeploymentServerCubeName>
    <DeploymentOptionProcessing>Default</DeploymentOptionProcessing>
    <DeploymentOptionTransactionalDeployment>False</DeploymentOptionTransactionalDeployment>
    <DeploymentOptionDirectQueryMode>InMemory</DeploymentOptionDirectQueryMode>
    <DeploymentOptionQueryImpersonation>Default</DeploymentOptionQueryImpersonation>
  </PropertyGroup>
  <PropertyGroup Condition="" '$(Configuration)' == 'Development' "">
    <OutputPath>bin\</OutputPath>
    <DeploymentServerName>" + ssasServer + @"</DeploymentServerName>
    <DeploymentServerEdition>Developer</DeploymentServerEdition>
    <DeploymentServerVersion>Version_17_0</DeploymentServerVersion>
    <DeploymentServerDatabase>" + dbName + @"</DeploymentServerDatabase>
    <DeploymentServerCubeName>Model</DeploymentServerCubeName>
    <DeploymentOptionProcessing>Default</DeploymentOptionProcessing>
    <DeploymentOptionTransactionalDeployment>False</DeploymentOptionTransactionalDeployment>
    <DeploymentOptionDirectQueryMode>InMemory</DeploymentOptionDirectQueryMode>
    <DeploymentOptionQueryImpersonation>Default</DeploymentOptionQueryImpersonation>
  </PropertyGroup>
  <ItemGroup />
  <ItemGroup>
    <Compile Include=""Model.bim"">
      <SubType>Code</SubType>
    </Compile>
  </ItemGroup>
  <Import Project=""$(MSBuildExtensionsPath)\Business Intelligence Semantic Model\1.0\Microsoft.AnalysisServices.VSHostBuilder.targets"" />
</Project>
";
            File.WriteAllText(Path.Combine(projDir, "APE5_Tabular_AdventureWorksDW.smproj"), smproj, new UTF8Encoding(false));

            // 3) Model.bim.settings (IntegratedWorkspaceMode = false -> usa DESTROYER\TABULAR directamente)
            string settingsXml =
@"<?xml version=""1.0"" encoding=""utf-8""?>
<ProjectSettings xmlns:xsi=""http://www.w3.org/2001/XMLSchema-instance"" xmlns:xsd=""http://www.w3.org/2001/XMLSchema"">
  <WorkspaceDatabase>APE5_Tabular_AdventureWorksDW_Workspace</WorkspaceDatabase>
  <WorkspaceServer>" + ssasServer + @"</WorkspaceServer>
  <UseIntegratedWorkspace>false</UseIntegratedWorkspace>
</ProjectSettings>
";
            File.WriteAllText(Path.Combine(projDir, "Model.bim.settings"), settingsXml, new UTF8Encoding(false));
        }
    }
}
