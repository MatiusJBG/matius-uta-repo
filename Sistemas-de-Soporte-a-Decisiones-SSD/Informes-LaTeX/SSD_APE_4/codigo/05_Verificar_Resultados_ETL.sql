/*
===============================================================================
  APE - Servicios de SQL Server: Integration Services (SSIS)
  Verificacion de resultados del paquete ETL_AdventureWorksDW.dtsx
  Instancia: DESTROYER\MULTIDIMENSIONAL | BD: AdventureWorksDW_ETL_APE
===============================================================================
*/

USE [AdventureWorksDW_ETL_APE];
GO

-- 1. Registro de Auditoria de Ejecucion ETL
SELECT
    AuditoriaID,
    PaqueteNombre,
    CONVERT(VARCHAR(19), FechaEjecucion, 120) AS FechaEjecucion,
    FilasTerritorio,
    FilasProducto,
    FilasCliente,
    FilasVentasMargenAlto,
    FilasVentasMargenMod,
    FilasResumenAnual,
    Estado
FROM dbo.ETL_AuditoriaCarga
ORDER BY AuditoriaID DESC;
GO

-- 2. Resumen Anual de Ventas por Territorio (Top 15 por Ventas)
SELECT TOP 15
    r.Anio,
    t.Grupo,
    t.Pais,
    t.Region,
    r.TotalLineas,
    r.TotalUnidades,
    CAST(r.VentasTotales AS DECIMAL(18,2)) AS VentasTotales,
    CAST(r.CostoTotal AS DECIMAL(18,2))    AS CostoTotal,
    CAST(r.UtilidadTotal AS DECIMAL(18,2)) AS UtilidadTotal,
    CAST((r.UtilidadTotal / NULLIF(r.VentasTotales, 0)) * 100.0 AS DECIMAL(6,2)) AS MargenPct
FROM dbo.FactResumenAnualTerritorio r
INNER JOIN dbo.DimTerritorio t ON r.TerritoryKey = t.TerritoryKey
ORDER BY r.VentasTotales DESC;
GO

-- 3. Comparativa del Conditional Split (Margen Alto >= 41% vs Moderado < 41%)
SELECT
    N'Margen Alto (>= 41%)' AS Segmento,
    COUNT(*)                AS Lineas,
    SUM(Cantidad)           AS Unidades,
    CAST(SUM(MontoVenta) AS DECIMAL(18,2))    AS VentasTotales,
    CAST(SUM(UtilidadBruta) AS DECIMAL(18,2)) AS UtilidadTotal,
    CAST(AVG(MargenPorcentaje) * 100.0 AS DECIMAL(6,2)) AS MargenPromedioPct
FROM dbo.FactVentasInternet_MargenAlto
UNION ALL
SELECT
    N'Margen Moderado (< 41%)' AS Segmento,
    COUNT(*)                   AS Lineas,
    SUM(Cantidad)              AS Unidades,
    CAST(SUM(MontoVenta) AS DECIMAL(18,2))    AS VentasTotales,
    CAST(SUM(UtilidadBruta) AS DECIMAL(18,2)) AS UtilidadTotal,
    CAST(AVG(MargenPorcentaje) * 100.0 AS DECIMAL(6,2)) AS MargenPromedioPct
FROM dbo.FactVentasInternet_MargenModerado;
GO
