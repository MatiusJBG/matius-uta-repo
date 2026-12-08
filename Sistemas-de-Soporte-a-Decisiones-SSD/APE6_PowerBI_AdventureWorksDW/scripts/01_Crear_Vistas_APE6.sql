USE [AdventureWorksDW2025];
GO
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER VIEW dbo.vw_APE6_DimDate AS
SELECT
    DateKey,
    CAST(FullDateAlternateKey AS DATETIME) AS FullDateAlternateKey,
    CAST(CalendarYear AS BIGINT) AS Anio,
    CONCAT('T', CalendarQuarter) AS Trimestre,
    CAST(CalendarQuarter AS BIGINT) AS CalendarQuarter,
    EnglishMonthName AS Mes,
    CAST(MonthNumberOfYear AS BIGINT) AS MonthNumberOfYear,
    EnglishDayNameOfWeek AS DiaSemana,
    CONCAT(CalendarYear, '-', RIGHT(CONCAT('0', MonthNumberOfYear), 2)) AS AnioMes,
    CAST(CalendarYear * 100 + MonthNumberOfYear AS BIGINT) AS AnioMesOrden
FROM dbo.DimDate
WHERE CalendarYear BETWEEN 2010 AND 2014;
GO

CREATE OR ALTER VIEW dbo.vw_APE6_DimProduct AS
SELECT
    CAST(p.ProductKey AS BIGINT) AS ProductKey,
    p.ProductAlternateKey AS CodigoProducto,
    p.EnglishProductName AS Producto,
    COALESCE(c.EnglishProductCategoryName, 'Sin Categoria') AS Categoria,
    COALESCE(sc.EnglishProductSubcategoryName, 'Sin Subcategoria') AS Subcategoria,
    COALESCE(p.Color, 'N/A') AS Color,
    CAST(COALESCE(p.StandardCost, 0) AS DECIMAL(18,4)) AS CostoEstandar,
    CAST(COALESCE(p.ListPrice, 0) AS DECIMAL(18,4)) AS PrecioLista
FROM dbo.DimProduct p
LEFT JOIN dbo.DimProductSubcategory sc ON p.ProductSubcategoryKey = sc.ProductSubcategoryKey
LEFT JOIN dbo.DimProductCategory c ON sc.ProductCategoryKey = c.ProductCategoryKey;
GO

CREATE OR ALTER VIEW dbo.vw_APE6_DimCustomer AS
SELECT
    CAST(c.CustomerKey AS BIGINT) AS CustomerKey,
    LTRIM(RTRIM(CONCAT(c.FirstName, ' ', COALESCE(c.MiddleName + ' ', ''), c.LastName))) AS NombreCliente,
    CASE c.Gender WHEN 'M' THEN 'Masculino' WHEN 'F' THEN 'Femenino' ELSE 'No Especificado' END AS Genero,
    COALESCE(c.EnglishEducation, 'No Especificado') AS Educacion,
    COALESCE(c.EnglishOccupation, 'No Especificado') AS Ocupacion,
    COALESCE(g.City, 'Desconocida') AS Ciudad,
    COALESCE(g.EnglishCountryRegionName, 'Desconocido') AS Pais,
    CAST(COALESCE(c.YearlyIncome, 0) AS DECIMAL(18,2)) AS IngresoAnual
FROM dbo.DimCustomer c
LEFT JOIN dbo.DimGeography g ON c.GeographyKey = g.GeographyKey;
GO

CREATE OR ALTER VIEW dbo.vw_APE6_DimSalesTerritory AS
SELECT
    CAST(SalesTerritoryKey AS BIGINT) AS SalesTerritoryKey,
    SalesTerritoryGroup AS Grupo,
    SalesTerritoryCountry AS Pais,
    SalesTerritoryRegion AS Region
FROM dbo.DimSalesTerritory;
GO

CREATE OR ALTER VIEW dbo.vw_APE6_DimPromotion AS
SELECT
    CAST(PromotionKey AS BIGINT) AS PromotionKey,
    EnglishPromotionName AS Promocion,
    EnglishPromotionType AS TipoPromocion,
    EnglishPromotionCategory AS CategoriaPromocion,
    CAST(COALESCE(DiscountPct, 0) AS DECIMAL(18,4)) AS PorcentajeDescuento
FROM dbo.DimPromotion;
GO

CREATE OR ALTER VIEW dbo.vw_APE6_FactInternetSales AS
SELECT
    SalesOrderNumber,
    CAST(SalesOrderLineNumber AS BIGINT) AS SalesOrderLineNumber,
    CAST(OrderDateKey AS BIGINT) AS OrderDateKey,
    CAST(ProductKey AS BIGINT) AS ProductKey,
    CAST(CustomerKey AS BIGINT) AS CustomerKey,
    CAST(SalesTerritoryKey AS BIGINT) AS SalesTerritoryKey,
    CAST(PromotionKey AS BIGINT) AS PromotionKey,
    CAST(OrderDate AS DATETIME) AS OrderDate,
    CAST(DueDate AS DATETIME) AS DueDate,
    CAST(ShipDate AS DATETIME) AS ShipDate,
    CAST(OrderQuantity AS BIGINT) AS OrderQuantity,
    CAST(UnitPrice AS DECIMAL(18,4)) AS UnitPrice,
    CAST(SalesAmount AS DECIMAL(18,4)) AS SalesAmount,
    CAST(TotalProductCost AS DECIMAL(18,4)) AS TotalProductCost,
    CAST(TaxAmt AS DECIMAL(18,4)) AS TaxAmt,
    CAST(Freight AS DECIMAL(18,4)) AS Freight
FROM dbo.FactInternetSales;
GO

SELECT
    (SELECT COUNT(*) FROM dbo.vw_APE6_DimDate) AS Filas_DimDate,
    (SELECT COUNT(*) FROM dbo.vw_APE6_DimProduct) AS Filas_DimProduct,
    (SELECT COUNT(*) FROM dbo.vw_APE6_DimCustomer) AS Filas_DimCustomer,
    (SELECT COUNT(*) FROM dbo.vw_APE6_DimSalesTerritory) AS Filas_DimSalesTerritory,
    (SELECT COUNT(*) FROM dbo.vw_APE6_DimPromotion) AS Filas_DimPromotion,
    (SELECT COUNT(*) FROM dbo.vw_APE6_FactInternetSales) AS Filas_FactInternetSales;
GO
