/*
===============================================================================
  Adventure Works Cycles - Auditoría SQL de Calidad, Cero Duplicados y Planes
  Archivo: 03_Verify_SQL_Quality_And_Plans.sql
  Propósito:
    1. Demostrar ausencia total de duplicidad tras cruzar ProductCostHistory.
    2. Cuadre financiero exacto (Ingresos, Costos, Flete prorrateado) vs OLTP.
    3. Auditoría de valores NULL en dimensiones y hechos.
    4. Comparación de planes de ejecución y estadísticas de I/O (SARGable vs no SARGable).
===============================================================================
*/

USE AdventureWorks_BI_DM;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;

PRINT '=== 1. AUDITORIA DE DUPLICIDAD Y CUADRE DE FILAS (ProductCostHistory) ===';
SELECT
    (SELECT COUNT(*) FROM AdventureWorks2025.Sales.SalesOrderDetail) AS OLTP_DetailRows,
    (SELECT COUNT(*) FROM bi.FactSales)                              AS DM_FactSalesRows,
    (SELECT COUNT(DISTINCT SalesOrderDetailID) FROM bi.FactSales)    AS DM_DistinctDetailIDs,
    (SELECT COUNT(*) FROM bi.FactSales) - (SELECT COUNT(DISTINCT SalesOrderDetailID) FROM bi.FactSales) AS DuplicateRowCount;

PRINT '=== 2. CUADRE FINANCIERO EXACTO (OLTP vs DATA MART) ===';
SELECT
    CAST((SELECT SUM(LineTotal) FROM AdventureWorks2025.Sales.SalesOrderDetail) AS DECIMAL(18,2)) AS OLTP_NetSales,
    CAST((SELECT SUM(NetSalesAmount) FROM bi.FactSales) AS DECIMAL(18,2))                         AS DM_NetSales,
    CAST((SELECT SUM(Freight) FROM AdventureWorks2025.Sales.SalesOrderHeader) AS DECIMAL(18,2))   AS OLTP_HeaderFreight,
    CAST((SELECT SUM(AllocatedFreight) FROM bi.FactSales) AS DECIMAL(18,2))                       AS DM_AllocatedFreight;

PRINT '=== 3. AUDITORIA DE MANEJO DE NULLs ===';
SELECT
    SUM(CASE WHEN OrderDateKey IS NULL THEN 1 ELSE 0 END)     AS Null_OrderDateKey,
    SUM(CASE WHEN ProductKey IS NULL THEN 1 ELSE 0 END)       AS Null_ProductKey,
    SUM(CASE WHEN CustomerKey IS NULL THEN 1 ELSE 0 END)      AS Null_CustomerKey,
    SUM(CASE WHEN SalesPersonKey IS NULL THEN 1 ELSE 0 END)   AS Null_SalesPersonKey,
    SUM(CASE WHEN TerritoryKey IS NULL THEN 1 ELSE 0 END)     AS Null_TerritoryKey,
    SUM(CASE WHEN UnitStandardCost IS NULL THEN 1 ELSE 0 END) AS Null_UnitStandardCost,
    SUM(CASE WHEN OperatingProfit IS NULL THEN 1 ELSE 0 END)  AS Null_OperatingProfit,
    SUM(CASE WHEN SalesPersonKey = -1 THEN 1 ELSE 0 END)      AS OnlineSinEjecutivo_Mapeado
FROM bi.FactSales;

SELECT
    COUNT(*) AS TotalDimProducts,
    SUM(CASE WHEN ProductLineName = 'Sin Línea' THEN 1 ELSE 0 END)      AS ProductosSinLineaMapeados,
    SUM(CASE WHEN CategoryName = 'Sin Categoría' THEN 1 ELSE 0 END)     AS ProductosSinCategoriaMapeados
FROM bi.DimProduct;

SELECT
    CustomerType,
    COUNT(*) AS TotalClientes,
    COUNT(DISTINCT CASE WHEN StoreID > 0 THEN StoreID END) AS DistinctStores
FROM bi.DimCustomer
GROUP BY CustomerType;

PRINT '=== 4. VERIFICACION DE EFICIENCIA EN PLANES DE EJECUCION (SARGable + Covering Index) ===';
SET STATISTICS IO ON;
SET STATISTICS TIME ON;

-- Consulta analítica SARGable usando rangos enteros de DateKey (aprovecha IX_FactSales_OrderDate_Product)
SELECT
    d.CalendarYear,
    p.CategoryName,
    p.ProductLineName,
    c.ChannelName,
    COUNT(*) AS Lineas,
    CAST(SUM(f.GrossAmount) AS DECIMAL(18,2)) AS IngresoBruto,
    CAST(SUM(f.DiscountAmount) AS DECIMAL(18,2)) AS Descuentos,
    CAST(SUM(f.NetSalesAmount) AS DECIMAL(18,2)) AS IngresoNeto,
    CAST(SUM(f.COGSAmount) AS DECIMAL(18,2)) AS CostoEstandar,
    CAST(SUM(f.AllocatedFreight) AS DECIMAL(18,2)) AS FleteAsignado,
    CAST(SUM(f.OperatingProfit) AS DECIMAL(18,2)) AS UtilidadOperativa,
    CAST(100.0 * SUM(f.OperatingProfit) / NULLIF(SUM(f.NetSalesAmount), 0) AS DECIMAL(6,2)) AS MargenOperativoPct
FROM bi.FactSales f
INNER JOIN bi.DimDate d    ON f.OrderDateKey = d.DateKey
INNER JOIN bi.DimProduct p ON f.ProductKey   = p.ProductKey
INNER JOIN bi.DimChannel c ON f.ChannelKey   = c.ChannelKey
WHERE f.OrderDateKey >= 20230101 AND f.OrderDateKey < 20250101
GROUP BY d.CalendarYear, p.CategoryName, p.ProductLineName, c.ChannelName
ORDER BY d.CalendarYear, p.CategoryName, c.ChannelName;

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;

PRINT '=== 5. RESUMEN EJECUTIVO DE RIESGO DE ABANDONO CORPORATIVO B2B (RFM + CADENCIA) ===';
;WITH B2BOrders AS (
    SELECT
        c.CustomerKey,
        c.StoreID,
        c.CustomerName,
        c.AssignedTerritoryGroup,
        f.SalesOrderID,
        d.FullDate AS OrderDate,
        SUM(f.NetSalesAmount) AS OrderNetSales,
        SUM(f.OperatingProfit) AS OrderOpProfit,
        LAG(d.FullDate) OVER (PARTITION BY c.CustomerKey ORDER BY d.FullDate, f.SalesOrderID) AS PrevOrderDate
    FROM bi.DimCustomer c
    INNER JOIN bi.FactSales f ON c.CustomerKey = f.CustomerKey
    INNER JOIN bi.DimDate d   ON f.OrderDateKey = d.DateKey
    WHERE c.CustomerType = 'Corporativo B2B'
    GROUP BY c.CustomerKey, c.StoreID, c.CustomerName, c.AssignedTerritoryGroup, f.SalesOrderID, d.FullDate
),
StoreRFM AS (
    SELECT
        c.CustomerKey,
        c.StoreID,
        c.CustomerName,
        c.AssignedTerritoryGroup,
        COUNT(DISTINCT o.SalesOrderID) AS OrderCount,
        MAX(o.OrderDate) AS LastOrderDate,
        DATEDIFF(DAY, MAX(o.OrderDate), CAST('2025-06-29' AS DATE)) AS RecencyDays,
        COALESCE(AVG(CAST(DATEDIFF(DAY, o.PrevOrderDate, o.OrderDate) AS DECIMAL(10,2))), 90.0) AS AvgCadenceDays,
        CAST(COALESCE(SUM(o.OrderNetSales), 0) AS DECIMAL(18,2)) AS HistoricalRevenue,
        CAST(COALESCE(SUM(o.OrderOpProfit), 0) AS DECIMAL(18,2)) AS HistoricalOpProfit
    FROM bi.DimCustomer c
    LEFT JOIN B2BOrders o ON c.CustomerKey = o.CustomerKey
    WHERE c.CustomerType = 'Corporativo B2B'
    GROUP BY c.CustomerKey, c.StoreID, c.CustomerName, c.AssignedTerritoryGroup
)
SELECT
    CASE
        WHEN OrderCount = 0 THEN '0. Sin Compras (Inactivo)'
        WHEN RecencyDays > 365 THEN '1. Crítico (>365 días)'
        WHEN RecencyDays > 180 THEN '2. Alto (181-365 días)'
        WHEN RecencyDays > 120 THEN '3. Medio (121-180 días)'
        ELSE '4. Bajo (Activo <=120 días)'
    END AS RiesgoAbandono,
    COUNT(*) AS TiendasCorporativas,
    CAST(SUM(HistoricalRevenue) AS DECIMAL(18,2)) AS IngresoHistorico,
    CAST(SUM(HistoricalOpProfit) AS DECIMAL(18,2)) AS UtilidadOperativaHistorica
FROM StoreRFM
GROUP BY CASE
        WHEN OrderCount = 0 THEN '0. Sin Compras (Inactivo)'
        WHEN RecencyDays > 365 THEN '1. Crítico (>365 días)'
        WHEN RecencyDays > 180 THEN '2. Alto (181-365 días)'
        WHEN RecencyDays > 120 THEN '3. Medio (121-180 días)'
        ELSE '4. Bajo (Activo <=120 días)'
    END
ORDER BY RiesgoAbandono;
GO
