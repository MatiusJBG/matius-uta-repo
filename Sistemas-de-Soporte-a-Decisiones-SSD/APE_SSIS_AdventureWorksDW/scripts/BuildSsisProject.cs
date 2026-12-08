using System;
using System.IO;
using System.Text;
using Microsoft.SqlServer.Dts.Runtime;
using Microsoft.SqlServer.Dts.Pipeline.Wrapper;
using Microsoft.SqlServer.Dts.Tasks.ExecuteSQLTask;
using RuntimeWrapper = Microsoft.SqlServer.Dts.Runtime.Wrapper;

namespace BuildSsisProject
{
    class Program
    {
        static void Main(string[] args)
        {
            string baseDir = @"c:\Users\Matius\Desktop\Universidad\SSD\APE_SSIS_AdventureWorksDW";
            string projDir = Path.Combine(baseDir, "APE_SSIS_AdventureWorksDW");
            string salidaDir = Path.Combine(baseDir, "salida");
            Directory.CreateDirectory(projDir);
            Directory.CreateDirectory(salidaDir);

            string csvPath = Path.Combine(salidaDir, "Resumen_Ventas_Anual_Territorio.csv");
            string dtsxPath = Path.Combine(projDir, "ETL_AdventureWorksDW.dtsx");

            Console.WriteLine("Construyendo paquete SSIS: " + dtsxPath);

            Application app = new Application();
            Package pkg = new Package();
            pkg.Name = "ETL_AdventureWorksDW";
            pkg.Description = "Paquete ETL SSIS para AdventureWorksDW2025 - APE Sistemas de Soporte de Decisiones (UTA FISEI)";
            pkg.CreatorName = @"DESTROYER\Matius";
            pkg.CreatorComputerName = "DESTROYER";
            pkg.LocaleID = 12298; // es-EC
            pkg.ProtectionLevel = DTSProtectionLevel.DontSaveSensitive;

            // =========================================================================
            // 1. CONNECTION MANAGERS
            // =========================================================================
            ConnectionManager cmOrigen = pkg.Connections.Add("OLEDB");
            cmOrigen.Name = "OLEDB_Origen_AdventureWorksDW2025";
            cmOrigen.Description = "Conexion OLE DB al origen de datos AdventureWorksDW2025 en DESTROYER\\MULTIDIMENSIONAL";
            cmOrigen.ConnectionString = @"Data Source=DESTROYER\MULTIDIMENSIONAL;Initial Catalog=AdventureWorksDW2025;Provider=SQLOLEDB.1;Integrated Security=SSPI;Auto Translate=False;";

            ConnectionManager cmDestino = pkg.Connections.Add("OLEDB");
            cmDestino.Name = "OLEDB_Destino_AdventureWorksDW_ETL";
            cmDestino.Description = "Conexion OLE DB a la base destino AdventureWorksDW_ETL_APE en DESTROYER\\MULTIDIMENSIONAL";
            cmDestino.ConnectionString = @"Data Source=DESTROYER\MULTIDIMENSIONAL;Initial Catalog=AdventureWorksDW_ETL_APE;Provider=SQLOLEDB.1;Integrated Security=SSPI;Auto Translate=False;";

            ConnectionManager cmFlatFile = pkg.Connections.Add("FLATFILE");
            cmFlatFile.Name = "FF_Resumen_Ventas_Excel";
            cmFlatFile.Description = "Archivo CSV compatible con Microsoft Excel con el resumen anual por territorio";
            cmFlatFile.ConnectionString = csvPath;
            ConfigureFlatFileConnection(cmFlatFile);

            // =========================================================================
            // 2. CONTROL FLOW: TASK 1 - LIMPIAR TABLAS DESTINO (EXECUTE SQL TASK)
            // =========================================================================
            TaskHost thClean = (TaskHost)pkg.Executables.Add("STOCK:SQLTask");
            thClean.Name = "SQL_Limpiar_Tablas_Destino";
            thClean.Description = "Limpia las tablas de hechos y dimensiones del Data Mart destino respetando la integridad referencial";
            ExecuteSQLTask sqlClean = (ExecuteSQLTask)thClean.InnerObject;
            sqlClean.Connection = cmDestino.Name;
            sqlClean.SqlStatementSource =
                "DELETE FROM dbo.FactResumenAnualTerritorio;\r\n" +
                "DELETE FROM dbo.FactVentasInternet_MargenModerado;\r\n" +
                "DELETE FROM dbo.FactVentasInternet_MargenAlto;\r\n" +
                "DELETE FROM dbo.DimCliente;\r\n" +
                "DELETE FROM dbo.DimProducto;\r\n" +
                "DELETE FROM dbo.DimTerritorio;";

            // =========================================================================
            // 3. CONTROL FLOW: SEQUENCE CONTAINER - CARGA DE DIMENSIONES
            // =========================================================================
            Sequence seqDims = (Sequence)pkg.Executables.Add("STOCK:Sequence");
            seqDims.Name = "SEQ_Carga_Dimensiones";
            seqDims.Description = "Contenedor secuencial para la carga paralela de dimensiones Territorio, Producto y Cliente";

            // 3A. DFT_Carga_DimTerritorio
            TaskHost thDimTerr = (TaskHost)seqDims.Executables.Add("STOCK:PipelineTask");
            thDimTerr.Name = "DFT_Carga_DimTerritorio";
            thDimTerr.Description = "Extrae territorios de venta desde DimSalesTerritory y los carga en dbo.DimTerritorio";
            BuildDftDimTerritorio((MainPipe)thDimTerr.InnerObject, cmOrigen, cmDestino);

            // 3B. DFT_Carga_DimProducto
            TaskHost thDimProd = (TaskHost)seqDims.Executables.Add("STOCK:PipelineTask");
            thDimProd.Name = "DFT_Carga_DimProducto";
            thDimProd.Description = "Extrae productos con categoria y subcategoria, calcula margen teorico y segmento de precio";
            BuildDftDimProducto((MainPipe)thDimProd.InnerObject, cmOrigen, cmDestino);

            // 3C. DFT_Carga_DimCliente
            TaskHost thDimCli = (TaskHost)seqDims.Executables.Add("STOCK:PipelineTask");
            thDimCli.Name = "DFT_Carga_DimCliente";
            thDimCli.Description = "Extrae clientes con geografia y clasifica segmento de ingreso anual";
            BuildDftDimCliente((MainPipe)thDimCli.InnerObject, cmOrigen, cmDestino);

            // =========================================================================
            // 4. CONTROL FLOW: DFT_Carga_FactVentasInternet
            // =========================================================================
            TaskHost thFactVentas = (TaskHost)pkg.Executables.Add("STOCK:PipelineTask");
            thFactVentas.Name = "DFT_Carga_FactVentasInternet";
            thFactVentas.Description = "Extrae 60,398 ventas por Internet, calcula rentabilidad y clasifica por Conditional Split";
            BuildDftFactVentas((MainPipe)thFactVentas.InnerObject, cmOrigen, cmDestino);

            // =========================================================================
            // 5. CONTROL FLOW: DFT_Resumen_Anual_Territorio
            // =========================================================================
            TaskHost thResumen = (TaskHost)pkg.Executables.Add("STOCK:PipelineTask");
            thResumen.Name = "DFT_Resumen_Anual_Territorio";
            thResumen.Description = "Agrega ventas por anio y territorio y distribuye via Multicast a SQL Server y archivo CSV/Excel";
            BuildDftResumenAnual((MainPipe)thResumen.InnerObject, cmDestino, cmFlatFile);

            // =========================================================================
            // 6. CONTROL FLOW: SQL_Registrar_Auditoria_ETL
            // =========================================================================
            TaskHost thAudit = (TaskHost)pkg.Executables.Add("STOCK:SQLTask");
            thAudit.Name = "SQL_Registrar_Auditoria_ETL";
            thAudit.Description = "Registra el conteo real de filas cargadas y el estado EXITOSO en dbo.ETL_AuditoriaCarga";
            ExecuteSQLTask sqlAudit = (ExecuteSQLTask)thAudit.InnerObject;
            sqlAudit.Connection = cmDestino.Name;
            sqlAudit.SqlStatementSource =
                "INSERT INTO dbo.ETL_AuditoriaCarga (\r\n" +
                "    PaqueteNombre, FechaEjecucion, FilasTerritorio, FilasProducto,\r\n" +
                "    FilasCliente, FilasVentasMargenAlto, FilasVentasMargenMod, FilasResumenAnual, Estado\r\n" +
                ")\r\n" +
                "SELECT\r\n" +
                "    N'ETL_AdventureWorksDW',\r\n" +
                "    GETDATE(),\r\n" +
                "    (SELECT COUNT(*) FROM dbo.DimTerritorio),\r\n" +
                "    (SELECT COUNT(*) FROM dbo.DimProducto),\r\n" +
                "    (SELECT COUNT(*) FROM dbo.DimCliente),\r\n" +
                "    (SELECT COUNT(*) FROM dbo.FactVentasInternet_MargenAlto),\r\n" +
                "    (SELECT COUNT(*) FROM dbo.FactVentasInternet_MargenModerado),\r\n" +
                "    (SELECT COUNT(*) FROM dbo.FactResumenAnualTerritorio),\r\n" +
                "    N'EXITOSO';";

            // =========================================================================
            // 7. PRECEDENCE CONSTRAINTS (CONTROL FLOW LINKS)
            // =========================================================================
            AddSuccessConstraint(pkg, thClean, seqDims);
            AddSuccessConstraint(pkg, seqDims, thFactVentas);
            AddSuccessConstraint(pkg, thFactVentas, thResumen);
            AddSuccessConstraint(pkg, thResumen, thAudit);

            // Save package XML
            app.SaveToXml(dtsxPath, pkg, null);
            Console.WriteLine("Paquete guardado en: " + dtsxPath);

            // =========================================================================
            // 8. VISUAL STUDIO 18 PROJECT FILES (.slnx, .dtproj, .database, Project.params)
            // =========================================================================
            WriteVsProjectFiles(baseDir, projDir, pkg);
            Console.WriteLine("Archivos de proyecto Visual Studio 18 generados correctamente.");
        }

        static void AddSuccessConstraint(Package pkg, Executable fromExec, Executable toExec)
        {
            PrecedenceConstraint pc = pkg.PrecedenceConstraints.Add(fromExec, toExec);
            pc.Value = DTSExecResult.Success;
            pc.EvalOp = DTSPrecedenceEvalOp.Constraint;
        }

        static void ConfigureFlatFileConnection(ConnectionManager cm)
        {
            RuntimeWrapper.IDTSConnectionManagerFlatFile100 ff =
                (RuntimeWrapper.IDTSConnectionManagerFlatFile100)cm.InnerObject;
            ff.Format = "Delimited";
            ff.ColumnNamesInFirstDataRow = true;
            ff.HeaderRowDelimiter = "\r\n";
            ff.RowDelimiter = "\r\n";
            ff.TextQualifier = "\"";
            ff.Unicode = false;
            ff.CodePage = 1252;
            ff.LocaleID = 1033;

            AddFlatFileCol(ff, "Anio", RuntimeWrapper.DataType.DT_I2, 0, 0, 0, ",");
            AddFlatFileCol(ff, "TerritoryKey", RuntimeWrapper.DataType.DT_I4, 0, 0, 0, ",");
            AddFlatFileCol(ff, "TotalLineas", RuntimeWrapper.DataType.DT_I8, 0, 0, 0, ",");
            AddFlatFileCol(ff, "TotalUnidades", RuntimeWrapper.DataType.DT_I8, 0, 0, 0, ",");
            AddFlatFileCol(ff, "VentasTotales", RuntimeWrapper.DataType.DT_NUMERIC, 0, 18, 4, ",");
            AddFlatFileCol(ff, "CostoTotal", RuntimeWrapper.DataType.DT_NUMERIC, 0, 18, 4, ",");
            AddFlatFileCol(ff, "UtilidadTotal", RuntimeWrapper.DataType.DT_NUMERIC, 0, 18, 4, "\r\n");
        }

        static void AddFlatFileCol(
            RuntimeWrapper.IDTSConnectionManagerFlatFile100 ff,
            string name,
            RuntimeWrapper.DataType dataType,
            int maxWidth,
            int precision,
            int scale,
            string delimiter)
        {
            RuntimeWrapper.IDTSConnectionManagerFlatFileColumn100 col = ff.Columns.Add();
            col.ColumnType = "Delimited";
            col.ColumnDelimiter = delimiter;
            col.DataType = dataType;
            col.MaximumWidth = maxWidth;
            col.DataPrecision = precision;
            col.DataScale = scale;
            col.TextQualified = true;
            ((RuntimeWrapper.IDTSName100)col).Name = name;
        }

        // =========================================================================
        // PIPELINE HELPERS
        // =========================================================================
        static IDTSComponentMetaData100 AddOleDbSource(
            MainPipe pipe, string name, ConnectionManager cm, string sqlCommand)
        {
            IDTSComponentMetaData100 src = pipe.ComponentMetaDataCollection.New();
            src.ComponentClassID = "Microsoft.OLEDBSource";
            CManagedComponentWrapper inst = src.Instantiate();
            inst.ProvideComponentProperties();
            src.Name = name;

            src.RuntimeConnectionCollection[0].ConnectionManagerID = cm.ID;
            src.RuntimeConnectionCollection[0].ConnectionManager = DtsConvert.GetExtendedInterface(cm);

            inst.SetComponentProperty("AccessMode", 2); // SQL Command
            inst.SetComponentProperty("SqlCommand", sqlCommand);

            inst.AcquireConnections(null);
            inst.ReinitializeMetaData();
            inst.ReleaseConnections();
            return src;
        }

        static IDTSComponentMetaData100 AddOleDbDestination(
            MainPipe pipe, string name, ConnectionManager cm, string tableName, IDTSOutput100 upstreamOutput)
        {
            IDTSComponentMetaData100 dst = pipe.ComponentMetaDataCollection.New();
            dst.ComponentClassID = "Microsoft.OLEDBDestination";
            CManagedComponentWrapper inst = dst.Instantiate();
            inst.ProvideComponentProperties();
            dst.Name = name;

            dst.RuntimeConnectionCollection[0].ConnectionManagerID = cm.ID;
            dst.RuntimeConnectionCollection[0].ConnectionManager = DtsConvert.GetExtendedInterface(cm);

            inst.SetComponentProperty("AccessMode", 3); // Table or view - fast load
            inst.SetComponentProperty("OpenRowset", tableName);
            inst.SetComponentProperty("FastLoadOptions", "TABLOCK,CHECK_CONSTRAINTS");
            inst.SetComponentProperty("FastLoadKeepNulls", false);
            inst.SetComponentProperty("FastLoadKeepIdentity", false);
            inst.SetComponentProperty("FastLoadMaxInsertCommitSize", 2147483647);

            IDTSPath100 path = pipe.PathCollection.New();
            path.AttachPathAndPropagateNotifications(upstreamOutput, dst.InputCollection[0]);

            inst.AcquireConnections(null);
            inst.ReinitializeMetaData();
            inst.ReleaseConnections();

            MapInputColumnsByName(dst, inst);
            return dst;
        }

        static void MapInputColumnsByName(IDTSComponentMetaData100 dst, CManagedComponentWrapper inst)
        {
            IDTSInput100 input = dst.InputCollection[0];
            IDTSVirtualInput100 vInput = input.GetVirtualInput();

            foreach (IDTSVirtualInputColumn100 vCol in vInput.VirtualInputColumnCollection)
            {
                IDTSExternalMetadataColumn100 extCol = FindExternalColumn(input.ExternalMetadataColumnCollection, vCol.Name);
                if (extCol != null)
                {
                    IDTSInputColumn100 inCol = inst.SetUsageType(input.ID, vInput, vCol.LineageID, DTSUsageType.UT_READONLY);
                    inst.MapInputColumn(input.ID, inCol.ID, extCol.ID);
                }
            }
        }

        static IDTSExternalMetadataColumn100 FindExternalColumn(IDTSExternalMetadataColumnCollection100 cols, string name)
        {
            foreach (IDTSExternalMetadataColumn100 c in cols)
            {
                if (string.Equals(c.Name, name, StringComparison.OrdinalIgnoreCase))
                    return c;
            }
            return null;
        }

        static IDTSComponentMetaData100 AddDerivedColumn(
            MainPipe pipe, string name, IDTSOutput100 upstreamOutput,
            Tuple<string, string, RuntimeWrapper.DataType, int, int, int>[] newCols)
        {
            IDTSComponentMetaData100 dc = pipe.ComponentMetaDataCollection.New();
            dc.ComponentClassID = "Microsoft.DerivedColumn";
            CManagedComponentWrapper inst = dc.Instantiate();
            inst.ProvideComponentProperties();
            dc.Name = name;

            IDTSPath100 path = pipe.PathCollection.New();
            path.AttachPathAndPropagateNotifications(upstreamOutput, dc.InputCollection[0]);

            IDTSInput100 input = dc.InputCollection[0];
            IDTSVirtualInput100 vInput = input.GetVirtualInput();
            // Only mark virtual input columns referenced in expressions as READONLY (avoids unused-column warnings)
            foreach (IDTSVirtualInputColumn100 vCol in vInput.VirtualInputColumnCollection)
            {
                string token = "[" + vCol.Name + "]";
                bool isUsed = false;
                foreach (var colDef in newCols)
                {
                    if (colDef.Item2.IndexOf(token, StringComparison.OrdinalIgnoreCase) >= 0)
                    {
                        isUsed = true;
                        break;
                    }
                }
                if (isUsed)
                {
                    inst.SetUsageType(input.ID, vInput, vCol.LineageID, DTSUsageType.UT_READONLY);
                }
            }

            IDTSOutput100 output = dc.OutputCollection[0];
            foreach (var colDef in newCols)
            {
                IDTSOutputColumn100 outCol = inst.InsertOutputColumnAt(output.ID, 0, colDef.Item1, "");
                outCol.SetDataTypeProperties(colDef.Item3, colDef.Item4, colDef.Item5, colDef.Item6, 0);

                string expr = BuildLineageExpression(colDef.Item2, input);
                inst.SetOutputColumnProperty(output.ID, outCol.ID, "Expression", expr);
                inst.SetOutputColumnProperty(output.ID, outCol.ID, "FriendlyExpression", colDef.Item2);
            }

            return dc;
        }

        static string BuildLineageExpression(string friendlyExpr, IDTSInput100 input)
        {
            // Replace [ColName] tokens with #LineageID (SSIS runtime Expression format)
            string result = friendlyExpr;
            foreach (IDTSInputColumn100 col in input.InputColumnCollection)
            {
                result = result.Replace("[" + col.Name + "]", "#" + col.LineageID);
            }
            return result;
        }

        // =========================================================================
        // 3A. DFT_Carga_DimTerritorio
        // =========================================================================
        static void BuildDftDimTerritorio(MainPipe pipe, ConnectionManager cmOrigen, ConnectionManager cmDestino)
        {
            string sql =
                "SELECT\r\n" +
                "    CAST(SalesTerritoryKey AS INT) AS TerritoryKey,\r\n" +
                "    CAST(COALESCE(SalesTerritoryRegion, N'N/A') AS NVARCHAR(50)) AS Region,\r\n" +
                "    CAST(COALESCE(SalesTerritoryCountry, N'N/A') AS NVARCHAR(50)) AS Pais,\r\n" +
                "    CAST(COALESCE(SalesTerritoryGroup, N'N/A') AS NVARCHAR(50)) AS Grupo\r\n" +
                "FROM dbo.DimSalesTerritory;";

            IDTSComponentMetaData100 src = AddOleDbSource(pipe, "SRC_DimSalesTerritory", cmOrigen, sql);
            AddOleDbDestination(pipe, "DST_DimTerritorio", cmDestino, "[dbo].[DimTerritorio]", src.OutputCollection[0]);
        }

        // =========================================================================
        // 3B. DFT_Carga_DimProducto
        // =========================================================================
        static void BuildDftDimProducto(MainPipe pipe, ConnectionManager cmOrigen, ConnectionManager cmDestino)
        {
            string sql =
                "SELECT\r\n" +
                "    CAST(p.ProductKey AS INT) AS ProductKey,\r\n" +
                "    CAST(COALESCE(p.ProductAlternateKey, N'N/A') AS NVARCHAR(30)) AS CodigoProducto,\r\n" +
                "    CAST(COALESCE(p.EnglishProductName, N'Sin Nombre') AS NVARCHAR(100)) AS Producto,\r\n" +
                "    CAST(COALESCE(c.EnglishProductCategoryName, N'Sin Categoria') AS NVARCHAR(50)) AS Categoria,\r\n" +
                "    CAST(COALESCE(sc.EnglishProductSubcategoryName, N'Sin Subcategoria') AS NVARCHAR(50)) AS Subcategoria,\r\n" +
                "    CAST(COALESCE(p.Color, N'N/A') AS NVARCHAR(25)) AS Color,\r\n" +
                "    CAST(COALESCE(p.StandardCost, 0) AS DECIMAL(18,4)) AS CostoEstandar,\r\n" +
                "    CAST(COALESCE(p.ListPrice, 0) AS DECIMAL(18,4)) AS PrecioLista\r\n" +
                "FROM dbo.DimProduct p\r\n" +
                "LEFT JOIN dbo.DimProductSubcategory sc ON p.ProductSubcategoryKey = sc.ProductSubcategoryKey\r\n" +
                "LEFT JOIN dbo.DimProductCategory c ON sc.ProductCategoryKey = c.ProductCategoryKey;";

            IDTSComponentMetaData100 src = AddOleDbSource(pipe, "SRC_DimProducto", cmOrigen, sql);

            IDTSComponentMetaData100 dc = AddDerivedColumn(pipe, "DC_Calcular_Margen_Producto", src.OutputCollection[0],
                new[]
                {
                    Tuple.Create("MargenTeorico", "(DT_NUMERIC,18,4)([PrecioLista] - [CostoEstandar])", RuntimeWrapper.DataType.DT_NUMERIC, 0, 18, 4),
                    Tuple.Create("SegmentoPrecio", "(DT_WSTR,20)([PrecioLista] >= 1000 ? \"Premium\" : ([PrecioLista] >= 100 ? \"Intermedio\" : \"Basico\"))", RuntimeWrapper.DataType.DT_WSTR, 20, 0, 0)
                });

            AddOleDbDestination(pipe, "DST_DimProducto", cmDestino, "[dbo].[DimProducto]", dc.OutputCollection[0]);
        }

        // =========================================================================
        // 3C. DFT_Carga_DimCliente
        // =========================================================================
        static void BuildDftDimCliente(MainPipe pipe, ConnectionManager cmOrigen, ConnectionManager cmDestino)
        {
            string sql =
                "SELECT\r\n" +
                "    CAST(c.CustomerKey AS INT) AS CustomerKey,\r\n" +
                "    CAST(LTRIM(RTRIM(CONCAT(c.FirstName, N' ', COALESCE(c.MiddleName + N' ', N''), c.LastName))) AS NVARCHAR(160)) AS NombreCompleto,\r\n" +
                "    CAST(CASE c.Gender WHEN 'M' THEN N'Masculino' WHEN 'F' THEN N'Femenino' ELSE N'No Especificado' END AS NVARCHAR(15)) AS Genero,\r\n" +
                "    CAST(COALESCE(g.City, N'Desconocida') AS NVARCHAR(50)) AS Ciudad,\r\n" +
                "    CAST(COALESCE(g.EnglishCountryRegionName, N'Desconocido') AS NVARCHAR(50)) AS Pais,\r\n" +
                "    CAST(COALESCE(c.YearlyIncome, 0) AS DECIMAL(18,2)) AS IngresoAnual\r\n" +
                "FROM dbo.DimCustomer c\r\n" +
                "LEFT JOIN dbo.DimGeography g ON c.GeographyKey = g.GeographyKey;";

            IDTSComponentMetaData100 src = AddOleDbSource(pipe, "SRC_DimCliente", cmOrigen, sql);

            IDTSComponentMetaData100 dc = AddDerivedColumn(pipe, "DC_Segmentar_Ingreso_Cliente", src.OutputCollection[0],
                new[]
                {
                    Tuple.Create("SegmentoIngreso", "(DT_WSTR,20)([IngresoAnual] >= 80000 ? \"Alto\" : ([IngresoAnual] >= 40000 ? \"Medio\" : \"Estandar\"))", RuntimeWrapper.DataType.DT_WSTR, 20, 0, 0)
                });

            AddOleDbDestination(pipe, "DST_DimCliente", cmDestino, "[dbo].[DimCliente]", dc.OutputCollection[0]);
        }

        // =========================================================================
        // 4. DFT_Carga_FactVentasInternet (Source -> Derived Column -> Conditional Split -> 2 Destinations)
        // =========================================================================
        static void BuildDftFactVentas(MainPipe pipe, ConnectionManager cmOrigen, ConnectionManager cmDestino)
        {
            string sql =
                "SELECT\r\n" +
                "    CAST(f.SalesOrderNumber AS NVARCHAR(25)) AS SalesOrderNumber,\r\n" +
                "    CAST(f.SalesOrderLineNumber AS TINYINT) AS SalesOrderLineNumber,\r\n" +
                "    CAST(f.OrderDateKey AS INT) AS OrderDateKey,\r\n" +
                "    CAST(d.CalendarYear AS SMALLINT) AS Anio,\r\n" +
                "    CAST(f.ProductKey AS INT) AS ProductKey,\r\n" +
                "    CAST(f.CustomerKey AS INT) AS CustomerKey,\r\n" +
                "    CAST(f.SalesTerritoryKey AS INT) AS TerritoryKey,\r\n" +
                "    CAST(f.OrderQuantity AS SMALLINT) AS Cantidad,\r\n" +
                "    CAST(f.SalesAmount AS DECIMAL(18,4)) AS MontoVenta,\r\n" +
                "    CAST(f.TotalProductCost AS DECIMAL(18,4)) AS CostoTotal,\r\n" +
                "    CAST(f.TaxAmt AS DECIMAL(18,4)) AS Impuesto,\r\n" +
                "    CAST(f.Freight AS DECIMAL(18,4)) AS Flete\r\n" +
                "FROM dbo.FactInternetSales f\r\n" +
                "INNER JOIN dbo.DimDate d ON f.OrderDateKey = d.DateKey;";

            IDTSComponentMetaData100 src = AddOleDbSource(pipe, "SRC_FactInternetSales", cmOrigen, sql);

            IDTSComponentMetaData100 dc = AddDerivedColumn(pipe, "DC_Calcular_Rentabilidad", src.OutputCollection[0],
                new[]
                {
                    Tuple.Create("UtilidadBruta", "(DT_NUMERIC,18,4)([MontoVenta] - [CostoTotal])", RuntimeWrapper.DataType.DT_NUMERIC, 0, 18, 4),
                    Tuple.Create("MargenPorcentaje", "(DT_NUMERIC,10,4)([MontoVenta] > 0 ? (([MontoVenta] - [CostoTotal]) / [MontoVenta]) : 0)", RuntimeWrapper.DataType.DT_NUMERIC, 0, 10, 4),
                    Tuple.Create("FechaCargaETL", "(DT_DBTIMESTAMP)GETDATE()", RuntimeWrapper.DataType.DT_DBTIMESTAMP, 0, 0, 0)
                });

            // Conditional Split
            IDTSComponentMetaData100 cs = pipe.ComponentMetaDataCollection.New();
            cs.ComponentClassID = "Microsoft.ConditionalSplit";
            CManagedComponentWrapper csInst = cs.Instantiate();
            csInst.ProvideComponentProperties();
            cs.Name = "CS_Clasificar_Margen";

            IDTSPath100 pathToCs = pipe.PathCollection.New();
            pathToCs.AttachPathAndPropagateNotifications(dc.OutputCollection[0], cs.InputCollection[0]);

            IDTSInput100 csInput = cs.InputCollection[0];
            IDTSVirtualInput100 csVInput = csInput.GetVirtualInput();
            foreach (IDTSVirtualInputColumn100 vCol in csVInput.VirtualInputColumnCollection)
            {
                if (string.Equals(vCol.Name, "MargenPorcentaje", StringComparison.OrdinalIgnoreCase))
                {
                    csInst.SetUsageType(csInput.ID, csVInput, vCol.LineageID, DTSUsageType.UT_READONLY);
                }
            }

            // Rename default output to MargenModerado
            IDTSOutput100 defaultOut = cs.OutputCollection[0];
            defaultOut.Name = "MargenModerado";

            // Add MargenAlto output
            IDTSOutput100 altoOut = csInst.InsertOutput(DTSInsertPlacement.IP_BEFORE, defaultOut.ID);
            altoOut.Name = "MargenAlto";
            altoOut.Description = "Ventas con margen bruto mayor o igual al 41%";
            altoOut.SynchronousInputID = csInput.ID;
            altoOut.ExclusionGroup = 1;

            string friendlyCond = "[MargenPorcentaje] >= (DT_NUMERIC,10,4)0.41";
            string lineageCond = BuildLineageExpression(friendlyCond, csInput);
            csInst.SetOutputProperty(altoOut.ID, "EvaluationOrder", 0);
            csInst.SetOutputProperty(altoOut.ID, "Expression", lineageCond);
            csInst.SetOutputProperty(altoOut.ID, "FriendlyExpression", friendlyCond);

            // Connect both outputs to respective OLE DB Destinations
            AddOleDbDestination(pipe, "DST_Ventas_MargenAlto", cmDestino, "[dbo].[FactVentasInternet_MargenAlto]", altoOut);
            AddOleDbDestination(pipe, "DST_Ventas_MargenModerado", cmDestino, "[dbo].[FactVentasInternet_MargenModerado]", defaultOut);
        }

        // =========================================================================
        // 5. DFT_Resumen_Anual_Territorio (Source -> Aggregate -> Multicast -> SQL + FlatFile CSV)
        // =========================================================================
        static void BuildDftResumenAnual(MainPipe pipe, ConnectionManager cmDestino, ConnectionManager cmFlatFile)
        {
            string sql =
                "SELECT Anio, TerritoryKey, CAST(Cantidad AS BIGINT) AS Cantidad, MontoVenta, CostoTotal, UtilidadBruta\r\n" +
                "FROM dbo.FactVentasInternet_MargenAlto\r\n" +
                "UNION ALL\r\n" +
                "SELECT Anio, TerritoryKey, CAST(Cantidad AS BIGINT) AS Cantidad, MontoVenta, CostoTotal, UtilidadBruta\r\n" +
                "FROM dbo.FactVentasInternet_MargenModerado;";

            IDTSComponentMetaData100 src = AddOleDbSource(pipe, "SRC_Ventas_Consolidadas", cmDestino, sql);

            // Aggregate transform
            IDTSComponentMetaData100 agg = pipe.ComponentMetaDataCollection.New();
            agg.ComponentClassID = "Microsoft.Aggregate";
            CManagedComponentWrapper aggInst = agg.Instantiate();
            aggInst.ProvideComponentProperties();
            agg.Name = "AGG_Resumen_Anio_Territorio";

            IDTSPath100 pathToAgg = pipe.PathCollection.New();
            pathToAgg.AttachPathAndPropagateNotifications(src.OutputCollection[0], agg.InputCollection[0]);

            IDTSInput100 aggInput = agg.InputCollection[0];
            IDTSVirtualInput100 aggVInput = aggInput.GetVirtualInput();
            foreach (IDTSVirtualInputColumn100 vCol in aggVInput.VirtualInputColumnCollection)
            {
                aggInst.SetUsageType(aggInput.ID, aggVInput, vCol.LineageID, DTSUsageType.UT_READONLY);
            }

            IDTSOutput100 aggOutput = agg.OutputCollection[0];
            // Clear any default output columns if present
            while (aggOutput.OutputColumnCollection.Count > 0)
            {
                aggOutput.OutputColumnCollection.RemoveObjectByIndex(0);
            }

            // AggregationType: 0 = GroupBy, 1 = Count, 2 = CountAll, 4 = Sum
            AddAggCol(aggInst, aggOutput, aggInput, "Anio", "Anio", 0);
            AddAggCol(aggInst, aggOutput, aggInput, "TerritoryKey", "TerritoryKey", 0);
            AddAggCountAll(aggInst, aggOutput, "TotalLineas");
            AddAggCol(aggInst, aggOutput, aggInput, "TotalUnidades", "Cantidad", 4);
            AddAggCol(aggInst, aggOutput, aggInput, "VentasTotales", "MontoVenta", 4);
            AddAggCol(aggInst, aggOutput, aggInput, "CostoTotal", "CostoTotal", 4);
            AddAggCol(aggInst, aggOutput, aggInput, "UtilidadTotal", "UtilidadBruta", 4);

            // Derived Column to convert TotalLineas (DT_UI8 from CountAll) to DT_I8 (BIGINT) & ensure exact DECIMAL(18,4)
            IDTSComponentMetaData100 dcCast = AddDerivedColumn(pipe, "DC_Ajustar_Tipos_Resumen", aggOutput,
                new[]
                {
                    Tuple.Create("TotalLineasInt", "(DT_I8)[TotalLineas]", RuntimeWrapper.DataType.DT_I8, 0, 0, 0),
                    Tuple.Create("VentasTotalesDec", "(DT_NUMERIC,18,4)[VentasTotales]", RuntimeWrapper.DataType.DT_NUMERIC, 0, 18, 4),
                    Tuple.Create("CostoTotalDec", "(DT_NUMERIC,18,4)[CostoTotal]", RuntimeWrapper.DataType.DT_NUMERIC, 0, 18, 4),
                    Tuple.Create("UtilidadTotalDec", "(DT_NUMERIC,18,4)[UtilidadTotal]", RuntimeWrapper.DataType.DT_NUMERIC, 0, 18, 4)
                });

            // Multicast
            IDTSComponentMetaData100 mc = pipe.ComponentMetaDataCollection.New();
            mc.ComponentClassID = "Microsoft.Multicast";
            CManagedComponentWrapper mcInst = mc.Instantiate();
            mcInst.ProvideComponentProperties();
            mc.Name = "MC_Destino_SQL_y_Excel";

            IDTSPath100 pathToMc = pipe.PathCollection.New();
            pathToMc.AttachPathAndPropagateNotifications(dcCast.OutputCollection[0], mc.InputCollection[0]);

            // Branch 1 -> OLE DB Destination (FactResumenAnualTerritorio)
            IDTSOutput100 mcOut1 = mc.OutputCollection[0];
            mcOut1.Name = "Salida_SQL_Server";

            IDTSComponentMetaData100 dstSql = pipe.ComponentMetaDataCollection.New();
            dstSql.ComponentClassID = "Microsoft.OLEDBDestination";
            CManagedComponentWrapper dstSqlInst = dstSql.Instantiate();
            dstSqlInst.ProvideComponentProperties();
            dstSql.Name = "DST_FactResumenAnualTerritorio";
            dstSql.RuntimeConnectionCollection[0].ConnectionManagerID = cmDestino.ID;
            dstSql.RuntimeConnectionCollection[0].ConnectionManager = DtsConvert.GetExtendedInterface(cmDestino);
            dstSqlInst.SetComponentProperty("AccessMode", 3);
            dstSqlInst.SetComponentProperty("OpenRowset", "[dbo].[FactResumenAnualTerritorio]");
            dstSqlInst.SetComponentProperty("FastLoadOptions", "TABLOCK,CHECK_CONSTRAINTS");

            IDTSPath100 pathToSql = pipe.PathCollection.New();
            pathToSql.AttachPathAndPropagateNotifications(mcOut1, dstSql.InputCollection[0]);

            dstSqlInst.AcquireConnections(null);
            dstSqlInst.ReinitializeMetaData();
            dstSqlInst.ReleaseConnections();

            MapExplicit(dstSql, dstSqlInst, new[,] {
                {"Anio", "Anio"},
                {"TerritoryKey", "TerritoryKey"},
                {"TotalLineasInt", "TotalLineas"},
                {"TotalUnidades", "TotalUnidades"},
                {"VentasTotalesDec", "VentasTotales"},
                {"CostoTotalDec", "CostoTotal"},
                {"UtilidadTotalDec", "UtilidadTotal"}
            });

            // Branch 2 -> Flat File Destination (CSV for Microsoft Excel)
            // Multicast automatically creates a second unused output once the first is attached!
            IDTSOutput100 mcOut2 = mc.OutputCollection[mc.OutputCollection.Count - 1];
            mcOut2.Name = "Salida_Archivo_Excel";

            IDTSComponentMetaData100 dstFf = pipe.ComponentMetaDataCollection.New();
            dstFf.ComponentClassID = "Microsoft.FlatFileDestination";
            CManagedComponentWrapper dstFfInst = dstFf.Instantiate();
            dstFfInst.ProvideComponentProperties();
            dstFf.Name = "DST_Archivo_Excel_CSV";
            dstFf.RuntimeConnectionCollection[0].ConnectionManagerID = cmFlatFile.ID;
            dstFf.RuntimeConnectionCollection[0].ConnectionManager = DtsConvert.GetExtendedInterface(cmFlatFile);
            dstFfInst.SetComponentProperty("Overwrite", true);

            IDTSPath100 pathToFf = pipe.PathCollection.New();
            pathToFf.AttachPathAndPropagateNotifications(mcOut2, dstFf.InputCollection[0]);

            dstFfInst.AcquireConnections(null);
            dstFfInst.ReinitializeMetaData();
            dstFfInst.ReleaseConnections();

            MapExplicit(dstFf, dstFfInst, new[,] {
                {"Anio", "Anio"},
                {"TerritoryKey", "TerritoryKey"},
                {"TotalLineasInt", "TotalLineas"},
                {"TotalUnidades", "TotalUnidades"},
                {"VentasTotalesDec", "VentasTotales"},
                {"CostoTotalDec", "CostoTotal"},
                {"UtilidadTotalDec", "UtilidadTotal"}
            });
        }

        static void AddAggCol(
            CManagedComponentWrapper aggInst, IDTSOutput100 aggOutput, IDTSInput100 aggInput,
            string outputName, string inputName, int aggType)
        {
            IDTSInputColumn100 inCol = null;
            foreach (IDTSInputColumn100 c in aggInput.InputColumnCollection)
            {
                if (string.Equals(c.Name, inputName, StringComparison.OrdinalIgnoreCase))
                {
                    inCol = c;
                    break;
                }
            }
            if (inCol == null) throw new Exception("Input column not found for Aggregate: " + inputName);

            IDTSOutputColumn100 outCol = aggInst.InsertOutputColumnAt(aggOutput.ID, aggOutput.OutputColumnCollection.Count, outputName, "");
            aggInst.SetOutputColumnProperty(aggOutput.ID, outCol.ID, "AggregationType", aggType);
            aggInst.SetOutputColumnProperty(aggOutput.ID, outCol.ID, "AggregationColumnId", inCol.LineageID);
        }

        static void AddAggCountAll(CManagedComponentWrapper aggInst, IDTSOutput100 aggOutput, string outputName)
        {
            IDTSOutputColumn100 outCol = aggInst.InsertOutputColumnAt(aggOutput.ID, aggOutput.OutputColumnCollection.Count, outputName, "");
            aggInst.SetOutputColumnProperty(aggOutput.ID, outCol.ID, "AggregationType", 2); // CountAll
            aggInst.SetOutputColumnProperty(aggOutput.ID, outCol.ID, "AggregationColumnId", 0);
        }

        static void MapExplicit(IDTSComponentMetaData100 dst, CManagedComponentWrapper inst, string[,] mapping)
        {
            IDTSInput100 input = dst.InputCollection[0];
            IDTSVirtualInput100 vInput = input.GetVirtualInput();

            for (int i = 0; i < mapping.GetLength(0); i++)
            {
                string srcColName = mapping[i, 0];
                string dstColName = mapping[i, 1];

                IDTSVirtualInputColumn100 vCol = null;
                foreach (IDTSVirtualInputColumn100 vc in vInput.VirtualInputColumnCollection)
                {
                    if (string.Equals(vc.Name, srcColName, StringComparison.OrdinalIgnoreCase))
                    {
                        vCol = vc;
                        break;
                    }
                }
                IDTSExternalMetadataColumn100 extCol = FindExternalColumn(input.ExternalMetadataColumnCollection, dstColName);
                if (vCol == null) throw new Exception("Virtual column not found: " + srcColName + " on " + dst.Name);
                if (extCol == null) throw new Exception("External column not found: " + dstColName + " on " + dst.Name);

                IDTSInputColumn100 inCol = inst.SetUsageType(input.ID, vInput, vCol.LineageID, DTSUsageType.UT_READONLY);
                inst.MapInputColumn(input.ID, inCol.ID, extCol.ID);
            }
        }

        // =========================================================================
        // 8. VISUAL STUDIO 18 SOLUTION & PROJECT FILES
        // =========================================================================
        static void WriteVsProjectFiles(string baseDir, string projDir, Package pkg)
        {
            string projGuid = "{" + Guid.NewGuid().ToString() + "}";
            string dbGuid = Guid.NewGuid().ToString();
            string paramGuid = "{" + Guid.NewGuid().ToString() + "}";
            string nowIso = DateTime.Now.ToString("yyyy-MM-ddTHH:mm:ss.fffffffzzz");
            string nowUtc = DateTime.UtcNow.ToString("yyyy-MM-ddTHH:mm:ss.fffffffZ");

            // 1) .slnx
            string slnx =
@"<Solution>
  <Configurations>
    <BuildType Name=""Development"" />
    <Platform Name=""Default"" />
  </Configurations>
  <Project Path=""APE_SSIS_AdventureWorksDW/APE_SSIS_AdventureWorksDW.dtproj"" Type=""c9674dcb-5085-4a16-b785-4c70dd1589bd"">
    <Platform Project=""?"" />
  </Project>
</Solution>
";
            File.WriteAllText(Path.Combine(baseDir, "APE_SSIS_AdventureWorksDW.slnx"), slnx, new UTF8Encoding(false));

            // 2) .database
            string databaseXml =
@"<Database xmlns:xsd=""http://www.w3.org/2001/XMLSchema"" xmlns:xsi=""http://www.w3.org/2001/XMLSchema-instance"" xmlns:ddl2=""http://schemas.microsoft.com/analysisservices/2003/engine/2"" xmlns:ddl2_2=""http://schemas.microsoft.com/analysisservices/2003/engine/2/2"" xmlns:ddl100_100=""http://schemas.microsoft.com/analysisservices/2008/engine/100/100"" xmlns:ddl200=""http://schemas.microsoft.com/analysisservices/2010/engine/200"" xmlns:ddl200_200=""http://schemas.microsoft.com/analysisservices/2010/engine/200/200"" xmlns:ddl300=""http://schemas.microsoft.com/analysisservices/2011/engine/300"" xmlns:ddl300_300=""http://schemas.microsoft.com/analysisservices/2011/engine/300/300"" xmlns:ddl400=""http://schemas.microsoft.com/analysisservices/2012/engine/400"" xmlns:ddl400_400=""http://schemas.microsoft.com/analysisservices/2012/engine/400/400"" xmlns:ddl500=""http://schemas.microsoft.com/analysisservices/2013/engine/500"" xmlns:ddl500_500=""http://schemas.microsoft.com/analysisservices/2013/engine/500/500"" xmlns:dwd=""http://schemas.microsoft.com/DataWarehouse/Designer/1.0"" dwd:design-time-name=""" + dbGuid + @""" xmlns=""http://schemas.microsoft.com/analysisservices/2003/engine"">
  <ID>APE_SSIS_AdventureWorksDW</ID>
  <Name>APE_SSIS_AdventureWorksDW</Name>
  <CreatedTimestamp>0001-01-01T00:00:00Z</CreatedTimestamp>
  <LastSchemaUpdate>0001-01-01T00:00:00Z</LastSchemaUpdate>
  <LastProcessed>0001-01-01T00:00:00Z</LastProcessed>
  <State>Unprocessed</State>
  <LastUpdate>0001-01-01T00:00:00Z</LastUpdate>
  <DataSourceImpersonationInfo>
    <ImpersonationMode>Default</ImpersonationMode>
    <ImpersonationInfoSecurity>Unchanged</ImpersonationInfoSecurity>
  </DataSourceImpersonationInfo>
</Database>";
            File.WriteAllText(Path.Combine(projDir, "APE_SSIS_AdventureWorksDW.database"), databaseXml, new UTF8Encoding(false));

            // 3) Project.params
            string projectParamsXml =
@"<?xml version=""1.0""?>
<SSIS:Parameters xmlns:SSIS=""www.microsoft.com/SqlServer/SSIS"">
  <SSIS:Parameter SSIS:Name=""ServidorSQL"">
    <SSIS:Properties>
      <SSIS:Property SSIS:Name=""ID"">" + paramGuid + @"</SSIS:Property>
      <SSIS:Property SSIS:Name=""CreationName""></SSIS:Property>
      <SSIS:Property SSIS:Name=""Description"">Instancia de SQL Server utilizada en el proceso ETL</SSIS:Property>
      <SSIS:Property SSIS:Name=""IncludeInDebugDump"">0</SSIS:Property>
      <SSIS:Property SSIS:Name=""Required"">0</SSIS:Property>
      <SSIS:Property SSIS:Name=""Sensitive"">0</SSIS:Property>
      <SSIS:Property SSIS:Name=""Value"">DESTROYER\MULTIDIMENSIONAL</SSIS:Property>
      <SSIS:Property SSIS:Name=""DataType"">18</SSIS:Property>
    </SSIS:Properties>
  </SSIS:Parameter>
</SSIS:Parameters>";
            File.WriteAllText(Path.Combine(projDir, "Project.params"), projectParamsXml, new UTF8Encoding(false));

            // 4) .dtproj
            string dtprojXml =
@"<?xml version=""1.0"" encoding=""utf-8""?>
<Project xmlns:xsd=""http://www.w3.org/2001/XMLSchema"" xmlns:xsi=""http://www.w3.org/2001/XMLSchema-instance"">
  <DeploymentModel>Project</DeploymentModel>
  <ProductVersion>17.0.1016.0</ProductVersion>
  <SchemaVersion>9.0.1.0</SchemaVersion>
  <Database>
    <Name>APE_SSIS_AdventureWorksDW.database</Name>
    <FullPath>APE_SSIS_AdventureWorksDW.database</FullPath>
  </Database>
  <DataSources />
  <DataSourceViews />
  <DeploymentModelSpecificContent>
    <Manifest>
      <SSIS:Project SSIS:ProtectionLevel=""DontSaveSensitive"" xmlns:SSIS=""www.microsoft.com/SqlServer/SSIS"">
        <SSIS:Properties>
          <SSIS:Property SSIS:Name=""ID"">" + projGuid + @"</SSIS:Property>
          <SSIS:Property SSIS:Name=""Name"">APE_SSIS_AdventureWorksDW</SSIS:Property>
          <SSIS:Property SSIS:Name=""VersionMajor"">1</SSIS:Property>
          <SSIS:Property SSIS:Name=""VersionMinor"">0</SSIS:Property>
          <SSIS:Property SSIS:Name=""VersionBuild"">0</SSIS:Property>
          <SSIS:Property SSIS:Name=""VersionComments""></SSIS:Property>
          <SSIS:Property SSIS:Name=""CreationDate"">" + nowIso + @"</SSIS:Property>
          <SSIS:Property SSIS:Name=""CreatorName"">DESTROYER\Matius</SSIS:Property>
          <SSIS:Property SSIS:Name=""CreatorComputerName"">DESTROYER</SSIS:Property>
          <SSIS:Property SSIS:Name=""Description"">Proyecto SSIS para APE de Sistemas de Soporte de Decisiones</SSIS:Property>
          <SSIS:Property SSIS:Name=""FormatVersion"">1</SSIS:Property>
        </SSIS:Properties>
        <SSIS:Packages>
          <SSIS:Package SSIS:Name=""ETL_AdventureWorksDW.dtsx"" SSIS:EntryPoint=""1"" />
        </SSIS:Packages>
        <SSIS:ConnectionManagers />
        <SSIS:DeploymentInfo>
          <SSIS:ProjectConnectionParameters />
          <SSIS:PackageInfo>
            <SSIS:PackageMetaData SSIS:Name=""ETL_AdventureWorksDW.dtsx"">
              <SSIS:Properties>
                <SSIS:Property SSIS:Name=""ID"">" + pkg.ID + @"</SSIS:Property>
                <SSIS:Property SSIS:Name=""Name"">ETL_AdventureWorksDW</SSIS:Property>
                <SSIS:Property SSIS:Name=""VersionMajor"">1</SSIS:Property>
                <SSIS:Property SSIS:Name=""VersionMinor"">0</SSIS:Property>
                <SSIS:Property SSIS:Name=""VersionBuild"">1</SSIS:Property>
                <SSIS:Property SSIS:Name=""VersionComments""></SSIS:Property>
                <SSIS:Property SSIS:Name=""VersionGUID"">" + pkg.VersionGUID + @"</SSIS:Property>
                <SSIS:Property SSIS:Name=""PackageFormatVersion"">8</SSIS:Property>
                <SSIS:Property SSIS:Name=""Description"">Paquete ETL SSIS para AdventureWorksDW2025</SSIS:Property>
                <SSIS:Property SSIS:Name=""ProtectionLevel"">0</SSIS:Property>
              </SSIS:Properties>
              <SSIS:Parameters />
            </SSIS:PackageMetaData>
          </SSIS:PackageInfo>
        </SSIS:DeploymentInfo>
      </SSIS:Project>
    </Manifest>
  </DeploymentModelSpecificContent>
  <ControlFlowParts />
  <Miscellaneous />
  <Configurations>
    <Configuration>
      <Name>Development</Name>
      <Options>
        <OutputPath>bin</OutputPath>
        <ConnectionMappings />
        <ConnectionProviderMappings />
        <ConnectionSecurityMappings />
        <DatabaseStorageLocations />
        <TargetServerVersion>SQLServer2025</TargetServerVersion>
        <AzureMode>false</AzureMode>
        <LinkedAzureTenantId />
        <LinkedAzureAccountId />
        <LinkedAzureSSISIR />
        <LinkedAzureStorage />
        <RemoteExecutionFolder />
        <ParameterConfigurationValues>
          <ConfigurationSetting>
            <Id>LastModifiedTime</Id>
            <Name>LastModifiedTime</Name>
            <Value xsi:type=""xsd:dateTime"">" + nowUtc + @"</Value>
          </ConfigurationSetting>
        </ParameterConfigurationValues>
      </Options>
    </Configuration>
  </Configurations>
</Project>";
            File.WriteAllText(Path.Combine(projDir, "APE_SSIS_AdventureWorksDW.dtproj"), dtprojXml, new UTF8Encoding(false));
        }
    }
}
