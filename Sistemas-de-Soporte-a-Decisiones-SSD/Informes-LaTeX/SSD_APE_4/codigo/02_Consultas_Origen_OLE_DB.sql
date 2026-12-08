-- ===========================================================================
-- Consultas de extraccion de los componentes OLE DB Source del paquete
-- Origen: AdventureWorksDW2025 (DESTROYER\MULTIDIMENSIONAL)
-- ===========================================================================

-- SRC_DimTerritorio  (DFT_Carga_DimTerritorio)
SELECT
    CAST(SalesTerritoryKey AS INT) AS TerritoryKey,
    CAST(COALESCE(SalesTerritoryRegion, N'N/A') AS NVARCHAR(50)) AS Region,
    CAST(COALESCE(SalesTerritoryCountry, N'N/A') AS NVARCHAR(50)) AS Pais,
    CAST(COALESCE(SalesTerritoryGroup, N'N/A') AS NVARCHAR(50)) AS Grupo
FROM dbo.DimSalesTerritory;

-- SRC_DimProducto  (DFT_Carga_DimProducto)
SELECT
    CAST(p.ProductKey AS INT) AS ProductKey,
    CAST(COALESCE(p.ProductAlternateKey, N'N/A') AS NVARCHAR(30)) AS CodigoProducto,
    CAST(COALESCE(p.EnglishProductName, N'Sin Nombre') AS NVARCHAR(100)) AS Producto,
    CAST(COALESCE(c.EnglishProductCategoryName, N'Sin Categoria') AS NVARCHAR(50)) AS Categoria,
    CAST(COALESCE(sc.EnglishProductSubcategoryName, N'Sin Subcategoria') AS NVARCHAR(50)) AS Subcategoria,
    CAST(COALESCE(p.Color, N'N/A') AS NVARCHAR(25)) AS Color,
    CAST(COALESCE(p.StandardCost, 0) AS DECIMAL(18,4)) AS CostoEstandar,
    CAST(COALESCE(p.ListPrice, 0) AS DECIMAL(18,4)) AS PrecioLista
FROM dbo.DimProduct p
LEFT JOIN dbo.DimProductSubcategory sc ON p.ProductSubcategoryKey = sc.ProductSubcategoryKey
LEFT JOIN dbo.DimProductCategory c ON sc.ProductCategoryKey = c.ProductCategoryKey;

-- SRC_DimCliente  (DFT_Carga_DimCliente)
SELECT
    CAST(c.CustomerKey AS INT) AS CustomerKey,
    CAST(LTRIM(RTRIM(CONCAT(c.FirstName, N' ', COALESCE(c.MiddleName + N' ', N''), c.LastName))) AS NVARCHAR(160)) AS NombreCompleto,
    CAST(CASE c.Gender WHEN 'M' THEN N'Masculino' WHEN 'F' THEN N'Femenino' ELSE N'No Especificado' END AS NVARCHAR(15)) AS Genero,
    CAST(COALESCE(g.City, N'Desconocida') AS NVARCHAR(50)) AS Ciudad,
    CAST(COALESCE(g.EnglishCountryRegionName, N'Desconocido') AS NVARCHAR(50)) AS Pais,
    CAST(COALESCE(c.YearlyIncome, 0) AS DECIMAL(18,2)) AS IngresoAnual
FROM dbo.DimCustomer c
LEFT JOIN dbo.DimGeography g ON c.GeographyKey = g.GeographyKey;

-- SRC_FactInternetSales  (DFT_Carga_FactVentasInternet)
SELECT
    CAST(f.SalesOrderNumber AS NVARCHAR(25)) AS SalesOrderNumber,
    CAST(f.SalesOrderLineNumber AS TINYINT) AS SalesOrderLineNumber,
    CAST(f.OrderDateKey AS INT) AS OrderDateKey,
    CAST(d.CalendarYear AS SMALLINT) AS Anio,
    CAST(f.ProductKey AS INT) AS ProductKey,
    CAST(f.CustomerKey AS INT) AS CustomerKey,
    CAST(f.SalesTerritoryKey AS INT) AS TerritoryKey,
    CAST(f.OrderQuantity AS SMALLINT) AS Cantidad,
    CAST(f.SalesAmount AS DECIMAL(18,4)) AS MontoVenta,
    CAST(f.TotalProductCost AS DECIMAL(18,4)) AS CostoTotal,
    CAST(f.TaxAmt AS DECIMAL(18,4)) AS Impuesto,
    CAST(f.Freight AS DECIMAL(18,4)) AS Flete
FROM dbo.FactInternetSales f
INNER JOIN dbo.DimDate d ON f.OrderDateKey = d.DateKey;

-- SRC_Ventas_Consolidadas  (DFT_Resumen_Anual_Territorio)
SELECT Anio, TerritoryKey, CAST(Cantidad AS BIGINT) AS Cantidad, MontoVenta, CostoTotal, UtilidadBruta
FROM dbo.FactVentasInternet_MargenAlto
UNION ALL
SELECT Anio, TerritoryKey, CAST(Cantidad AS BIGINT) AS Cantidad, MontoVenta, CostoTotal, UtilidadBruta
FROM dbo.FactVentasInternet_MargenModerado;
