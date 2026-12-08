/*
===============================================================================
  Adventure Works Cycles - Carga ETL Idempotente (DML)
  Archivo: 02_DML_Load_DataMart.sql
  Fuente:  AdventureWorks2025 -> Destino: AdventureWorks_BI_DM.bi
  Garantías técnicas:
    1. Cero duplicidad al cruzar Production.ProductCostHistory mediante
       intervalos semiabiertos [EffectiveFrom, EffectiveTo) con LEAD().
    2. Manejo defensivo de NULL (EndDate abierto, SalesPersonID en Online,
       ProductLine/Subcategory/Model nulos, división segura con NULLIF).
    3. Planes de ejecución eficientes: materialización indexada #CostIntervals,
       predicados SARGables y control de memoria de consulta.
===============================================================================
*/

USE AdventureWorks_BI_DM;
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRY
    BEGIN TRANSACTION;

    -- =========================================================================
    -- 0. Limpieza previa en orden seguro (Hechos -> Dimensiones)
    -- =========================================================================
    DELETE FROM bi.FactSalesQuota;
    DELETE FROM bi.FactSales;
    DELETE FROM bi.DimCustomer;
    DELETE FROM bi.DimProduct;
    DELETE FROM bi.DimSpecialOffer;
    DELETE FROM bi.DimSalesPerson;
    DELETE FROM bi.DimTerritory;
    DELETE FROM bi.DimChannel;
    DELETE FROM bi.DimDate;

    -- =========================================================================
    -- 1. Carga de bi.DimDate (2022-01-01 .. 2025-12-31)
    --    Incluye calendario estándar y períodos exactos de cuota fiscal (P01..P12)
    -- =========================================================================
    ;WITH QuotaCalendar AS (
        SELECT
            ROW_NUMBER() OVER (ORDER BY CAST(QuotaDate AS DATE)) AS QuotaPeriodSeq,
            CAST(QuotaDate AS DATE) AS PeriodStart,
            COALESCE(
                DATEADD(DAY, -1, LEAD(CAST(QuotaDate AS DATE)) OVER (ORDER BY CAST(QuotaDate AS DATE))),
                CAST('2025-05-29' AS DATE)
            ) AS PeriodEnd
        FROM (
            SELECT DISTINCT CAST(QuotaDate AS DATE) AS QuotaDate
            FROM AdventureWorks2025.Sales.SalesPersonQuotaHistory
        ) q
    ),
    DateGen AS (
        SELECT CAST('2022-01-01' AS DATE) AS FullDate
        UNION ALL
        SELECT DATEADD(DAY, 1, FullDate)
        FROM DateGen
        WHERE FullDate < CAST('2025-12-31' AS DATE)
    )
    INSERT INTO bi.DimDate (
        DateKey, FullDate, CalendarYear, CalendarQuarter, CalendarQuarterLabel,
        MonthNumber, MonthNameEs, YearMonth, YearMonthSort,
        FiscalYearCode, FiscalQuarterNum, QuotaPeriodSeq, QuotaPeriodLabel
    )
    SELECT
        CONVERT(INT, CONVERT(VARCHAR(8), d.FullDate, 112)) AS DateKey,
        d.FullDate,
        CAST(YEAR(d.FullDate) AS SMALLINT) AS CalendarYear,
        CAST(DATEPART(QUARTER, d.FullDate) AS TINYINT) AS CalendarQuarter,
        CAST(YEAR(d.FullDate) AS VARCHAR(4)) + '-T' + CAST(DATEPART(QUARTER, d.FullDate) AS VARCHAR(1)) AS CalendarQuarterLabel,
        CAST(MONTH(d.FullDate) AS TINYINT) AS MonthNumber,
        CASE MONTH(d.FullDate)
            WHEN 1  THEN 'Enero'      WHEN 2  THEN 'Febrero'   WHEN 3  THEN 'Marzo'
            WHEN 4  THEN 'Abril'      WHEN 5  THEN 'Mayo'      WHEN 6  THEN 'Junio'
            WHEN 7  THEN 'Julio'      WHEN 8  THEN 'Agosto'    WHEN 9  THEN 'Septiembre'
            WHEN 10 THEN 'Octubre'    WHEN 11 THEN 'Noviembre' ELSE 'Diciembre'
        END AS MonthNameEs,
        CONVERT(VARCHAR(7), d.FullDate, 120) AS YearMonth,
        (YEAR(d.FullDate) * 100) + MONTH(d.FullDate) AS YearMonthSort,
        CASE
            WHEN d.FullDate <  '2022-05-30' THEN 'FY2022'
            WHEN d.FullDate <= '2023-05-29' THEN 'FY2023'
            WHEN d.FullDate <= '2024-05-28' THEN 'FY2024'
            WHEN d.FullDate <= '2025-05-29' THEN 'FY2025'
            ELSE 'FY2026'
        END AS FiscalYearCode,
        CASE
            WHEN qc.QuotaPeriodSeq IS NOT NULL THEN CAST(((qc.QuotaPeriodSeq - 1) % 4) + 1 AS TINYINT)
            WHEN d.FullDate >= '2025-05-30'    THEN CAST(1 AS TINYINT)
            ELSE CAST(DATEPART(QUARTER, d.FullDate) AS TINYINT)
        END AS FiscalQuarterNum,
        CAST(COALESCE(qc.QuotaPeriodSeq, 0) AS SMALLINT) AS QuotaPeriodSeq,
        CASE
            WHEN qc.QuotaPeriodSeq IS NOT NULL THEN
                'P' + RIGHT('0' + CAST(qc.QuotaPeriodSeq AS VARCHAR(2)), 2) + ' (' +
                CONVERT(VARCHAR(10), qc.PeriodStart, 120) + ')'
            ELSE 'Fuera de Ciclo Cuotas'
        END AS QuotaPeriodLabel
    FROM DateGen d
    LEFT JOIN QuotaCalendar qc
        ON d.FullDate >= qc.PeriodStart
       AND d.FullDate <= qc.PeriodEnd
    OPTION (MAXRECURSION 2000);

    -- =========================================================================
    -- 2. Carga de bi.DimChannel
    -- =========================================================================
    INSERT INTO bi.DimChannel (ChannelKey, ChannelName, ChannelDescription)
    VALUES
        (1, 'Corporativo B2B', 'Ventas mayoristas a tiendas/distribuidores gestionadas por ejecutivos'),
        (2, 'Online B2C',      'Ventas directas en portal web a consumidores finales');

    -- =========================================================================
    -- 3. Carga de bi.DimTerritory (incluye -1 y territorios gerenciales por región)
    -- =========================================================================
    INSERT INTO bi.DimTerritory (TerritoryKey, TerritoryName, CountryRegionCode, TerritoryGroup)
    VALUES
        (-1,  'Corporativo Global / Sin Territorio', 'N/A',   'Corporativo Global'),
        (-10, 'Gerencia Regional North America',     'US/CA', 'North America'),
        (-20, 'Gerencia Regional Pacific',           'AU',    'Pacific'),
        (-30, 'Gerencia Regional Europe',            'EU',    'Europe');

    INSERT INTO bi.DimTerritory (TerritoryKey, TerritoryName, CountryRegionCode, TerritoryGroup)
    SELECT
        TerritoryID,
        Name,
        CountryRegionCode,
        [Group]
    FROM AdventureWorks2025.Sales.SalesTerritory;

    -- =========================================================================
    -- 4. Carga de bi.DimSalesPerson (incluye miembro -1 para OnlineOrderFlag=1)
    -- =========================================================================
    INSERT INTO bi.DimSalesPerson (
        SalesPersonKey, SalesPersonName, JobTitle, LoginID, EmailAddress,
        AssignedTerritoryName, AssignedTerritoryGroup, IsManager, CommissionPct, CurrentSalesQuota
    )
    VALUES (
        -1,
        'Canal Online / Sin Ejecutivo',
        'Canal Digital B2C',
        'adventure-works\online',
        'online@adventure-works.com',
        'Canal Online',
        'Online B2C',
        0,
        0.0000,
        0.0000
    );

    INSERT INTO bi.DimSalesPerson (
        SalesPersonKey, SalesPersonName, JobTitle, LoginID, EmailAddress,
        AssignedTerritoryName, AssignedTerritoryGroup, IsManager, CommissionPct, CurrentSalesQuota
    )
    SELECT
        sp.BusinessEntityID,
        LTRIM(RTRIM(p.FirstName + ' ' + COALESCE(p.MiddleName + ' ', '') + p.LastName)) AS SalesPersonName,
        COALESCE(e.JobTitle, 'Sales Representative') AS JobTitle,
        COALESCE(e.LoginID, 'adventure-works\unknown') AS LoginID,
        COALESCE(ea.EmailAddress, 'sin.correo@adventure-works.com') AS EmailAddress,
        COALESCE(
            st.Name,
            CASE
                WHEN e.JobTitle LIKE '%North American%' THEN 'Gerencia Regional North America'
                WHEN e.JobTitle LIKE '%Pacific%'        THEN 'Gerencia Regional Pacific'
                WHEN e.JobTitle LIKE '%European%'       THEN 'Gerencia Regional Europe'
                ELSE 'Corporativo Global'
            END
        ) AS AssignedTerritoryName,
        COALESCE(
            st.[Group],
            CASE
                WHEN e.JobTitle LIKE '%North American%' THEN 'North America'
                WHEN e.JobTitle LIKE '%Pacific%'        THEN 'Pacific'
                WHEN e.JobTitle LIKE '%European%'       THEN 'Europe'
                ELSE 'Corporativo Global'
            END
        ) AS AssignedTerritoryGroup,
        CASE WHEN e.JobTitle LIKE '%Manager%' OR e.JobTitle LIKE '%Director%' OR sp.TerritoryID IS NULL THEN 1 ELSE 0 END AS IsManager,
        COALESCE(sp.CommissionPct, 0) AS CommissionPct,
        COALESCE(sp.SalesQuota, 0) AS CurrentSalesQuota
    FROM AdventureWorks2025.Sales.SalesPerson sp
    INNER JOIN AdventureWorks2025.HumanResources.Employee e
        ON sp.BusinessEntityID = e.BusinessEntityID
    INNER JOIN AdventureWorks2025.Person.Person p
        ON sp.BusinessEntityID = p.BusinessEntityID
    LEFT JOIN AdventureWorks2025.Person.EmailAddress ea
        ON sp.BusinessEntityID = ea.BusinessEntityID
    LEFT JOIN AdventureWorks2025.Sales.SalesTerritory st
        ON sp.TerritoryID = st.TerritoryID;

    -- =========================================================================
    -- 5. Carga de bi.DimSpecialOffer
    -- =========================================================================
    INSERT INTO bi.DimSpecialOffer (
        PromotionKey, OfferDescription, OfferType, OfferCategory, DiscountPct, IsDiscountApplied
    )
    SELECT
        SpecialOfferID,
        Description,
        Type,
        Category,
        COALESCE(DiscountPct, 0),
        CASE WHEN COALESCE(DiscountPct, 0) > 0 THEN 1 ELSE 0 END
    FROM AdventureWorks2025.Sales.SpecialOffer;

    -- =========================================================================
    -- 6. Carga de bi.DimProduct (Manejo explícito de NULLs en líneas/atributos)
    -- =========================================================================
    INSERT INTO bi.DimProduct (
        ProductKey, ProductNumber, ProductName, CategoryName, SubcategoryName, ModelName,
        ProductLineCode, ProductLineName, ClassName, StyleName, ColorName,
        CurrentListPrice, CurrentStandardCost, IsManufactured, IsDiscontinued
    )
    SELECT
        p.ProductID,
        p.ProductNumber,
        p.Name AS ProductName,
        CASE COALESCE(pc.Name, 'Sin Categoría')
            WHEN 'Bikes'       THEN 'Bicicletas'
            WHEN 'Components'  THEN 'Componentes'
            WHEN 'Clothing'    THEN 'Ropa'
            WHEN 'Accessories' THEN 'Accesorios'
            ELSE COALESCE(pc.Name, 'Sin Categoría')
        END AS CategoryName,
        COALESCE(psc.Name, 'Sin Subcategoría') AS SubcategoryName,
        COALESCE(pm.Name, 'Sin Modelo') AS ModelName,
        COALESCE(NULLIF(LTRIM(RTRIM(p.ProductLine)), ''), 'N/A') AS ProductLineCode,
        CASE NULLIF(LTRIM(RTRIM(p.ProductLine)), '')
            WHEN 'R' THEN 'Ruta (Road)'
            WHEN 'M' THEN 'Montaña (Mountain)'
            WHEN 'T' THEN 'Turismo (Touring)'
            WHEN 'S' THEN 'Estándar (Standard)'
            ELSE 'Sin Línea'
        END AS ProductLineName,
        CASE NULLIF(LTRIM(RTRIM(p.Class)), '')
            WHEN 'H' THEN 'Alta (High)'
            WHEN 'M' THEN 'Media (Medium)'
            WHEN 'L' THEN 'Económica (Low)'
            ELSE 'Sin Clase'
        END AS ClassName,
        CASE NULLIF(LTRIM(RTRIM(p.Style)), '')
            WHEN 'U' THEN 'Universal'
            WHEN 'W' THEN 'Mujer'
            WHEN 'M' THEN 'Hombre'
            ELSE 'Sin Estilo'
        END AS StyleName,
        COALESCE(NULLIF(LTRIM(RTRIM(p.Color)), ''), 'Sin Color') AS ColorName,
        COALESCE(p.ListPrice, 0) AS CurrentListPrice,
        COALESCE(p.StandardCost, 0) AS CurrentStandardCost,
        COALESCE(p.MakeFlag, 0) AS IsManufactured,
        CASE WHEN p.SellEndDate IS NOT NULL THEN 1 ELSE 0 END AS IsDiscontinued
    FROM AdventureWorks2025.Production.Product p
    LEFT JOIN AdventureWorks2025.Production.ProductSubcategory psc
        ON p.ProductSubcategoryID = psc.ProductSubcategoryID
    LEFT JOIN AdventureWorks2025.Production.ProductCategory pc
        ON psc.ProductCategoryID = pc.ProductCategoryID
    LEFT JOIN AdventureWorks2025.Production.ProductModel pm
        ON p.ProductModelID = pm.ProductModelID;

    -- =========================================================================
    -- 7. Carga de bi.DimCustomer
    --    Nota: En Sales.Customer cada tienda B2B posee una fila "shell" con
    --    PersonID IS NULL y 0 pedidos. Deduplicamos por StoreID conservando la
    --    fila canónica con contacto (o la shell solo si nunca tuvo contacto)
    --    para evitar doble conteo de tiendas corporativas manteniendo 100% FK.
    -- =========================================================================
    ;WITH XMLNAMESPACES (DEFAULT 'http://schemas.microsoft.com/sqlserver/2004/07/adventure-works/StoreSurvey'),
    CustomerRanked AS (
        SELECT
            c.CustomerID,
            c.PersonID,
            c.StoreID,
            c.TerritoryID,
            CASE
                WHEN c.StoreID IS NULL THEN 1
                ELSE ROW_NUMBER() OVER (
                    PARTITION BY c.StoreID
                    ORDER BY CASE WHEN c.PersonID IS NOT NULL THEN 0 ELSE 1 END, c.CustomerID
                )
            END AS StoreRank
        FROM AdventureWorks2025.Sales.Customer c
    )
    INSERT INTO bi.DimCustomer (
        CustomerKey, CustomerType, StoreID, CustomerName,
        BusinessTypeCode, BusinessTypeName, Specialty,
        AnnualSalesDeclared, AnnualRevenueDeclared, NumberEmployees, YearOpened,
        AssignedSalesPersonKey, AssignedTerritoryName, AssignedTerritoryGroup
    )
    SELECT
        cr.CustomerID AS CustomerKey,
        CASE WHEN cr.StoreID IS NOT NULL THEN 'Corporativo B2B' ELSE 'Individual B2C' END AS CustomerType,
        COALESCE(cr.StoreID, -1) AS StoreID,
        CASE
            WHEN cr.StoreID IS NOT NULL THEN COALESCE(s.Name, 'Tienda Corporativa #' + CAST(cr.StoreID AS VARCHAR(10)))
            ELSE COALESCE(LTRIM(RTRIM(p.FirstName + ' ' + p.LastName)), 'Consumidor Online #' + CAST(cr.CustomerID AS VARCHAR(10)))
        END AS CustomerName,
        CASE
            WHEN cr.StoreID IS NULL THEN 'B2C'
            ELSE COALESCE(s.Demographics.value('(/StoreSurvey/BusinessType)[1]', 'VARCHAR(10)'), 'N/A')
        END AS BusinessTypeCode,
        CASE
            WHEN cr.StoreID IS NULL THEN 'Consumidor Final (B2C)'
            ELSE CASE s.Demographics.value('(/StoreSurvey/BusinessType)[1]', 'VARCHAR(10)')
                WHEN 'BM' THEN 'Distribuidor Mayorista (BM)'
                WHEN 'BS' THEN 'Tienda Especializada (BS)'
                WHEN 'OS' THEN 'Gran Superficie / Multi-Deporte (OS)'
                ELSE 'Sin Clasificación'
            END
        END AS BusinessTypeName,
        CASE
            WHEN cr.StoreID IS NULL THEN 'General B2C'
            ELSE COALESCE(s.Demographics.value('(/StoreSurvey/Specialty)[1]', 'VARCHAR(30)'), 'Sin Especialidad')
        END AS Specialty,
        CASE
            WHEN cr.StoreID IS NULL THEN CAST(0.00 AS DECIMAL(18,2))
            ELSE COALESCE(s.Demographics.value('(/StoreSurvey/AnnualSales)[1]', 'DECIMAL(18,2)'), 0.00)
        END AS AnnualSalesDeclared,
        CASE
            WHEN cr.StoreID IS NULL THEN CAST(0.00 AS DECIMAL(18,2))
            ELSE COALESCE(s.Demographics.value('(/StoreSurvey/AnnualRevenue)[1]', 'DECIMAL(18,2)'), 0.00)
        END AS AnnualRevenueDeclared,
        CASE
            WHEN cr.StoreID IS NULL THEN 0
            ELSE COALESCE(s.Demographics.value('(/StoreSurvey/NumberEmployees)[1]', 'INT'), 0)
        END AS NumberEmployees,
        CASE
            WHEN cr.StoreID IS NULL THEN CAST(0 AS SMALLINT)
            ELSE COALESCE(s.Demographics.value('(/StoreSurvey/YearOpened)[1]', 'SMALLINT'), 0)
        END AS YearOpened,
        COALESCE(s.SalesPersonID, -1) AS AssignedSalesPersonKey,
        COALESCE(st.Name, 'Sin Territorio') AS AssignedTerritoryName,
        COALESCE(st.[Group], 'Sin Región') AS AssignedTerritoryGroup
    FROM CustomerRanked cr
    LEFT JOIN AdventureWorks2025.Sales.Store s
        ON cr.StoreID = s.BusinessEntityID
    LEFT JOIN AdventureWorks2025.Person.Person p
        ON cr.PersonID = p.BusinessEntityID AND cr.StoreID IS NULL
    LEFT JOIN AdventureWorks2025.Sales.SalesTerritory st
        ON cr.TerritoryID = st.TerritoryID
    WHERE cr.StoreRank = 1;

    -- =========================================================================
    -- 8. Carga de bi.FactSales con intervalos indexados de ProductCostHistory
    --    y ProductListPriceHistory (Cero duplicidad, cero NULLs, plan óptimo)
    -- =========================================================================
    CREATE TABLE #CostIntervals (
        ProductID     INT            NOT NULL,
        EffectiveFrom DATETIME       NOT NULL,
        EffectiveTo   DATETIME       NOT NULL,
        StandardCost  DECIMAL(18,4)  NOT NULL,
        PRIMARY KEY CLUSTERED (ProductID, EffectiveFrom, EffectiveTo)
    );

    ;WITH RawCost AS (
        SELECT
            pch.ProductID,
            pch.StartDate,
            pch.StandardCost,
            ROW_NUMBER() OVER (PARTITION BY pch.ProductID ORDER BY pch.StartDate) AS SeqNo,
            LEAD(pch.StartDate) OVER (PARTITION BY pch.ProductID ORDER BY pch.StartDate) AS NextStartDate
        FROM AdventureWorks2025.Production.ProductCostHistory pch
    )
    INSERT INTO #CostIntervals (ProductID, EffectiveFrom, EffectiveTo, StandardCost)
    SELECT
        ProductID,
        CASE WHEN SeqNo = 1 THEN CAST('1900-01-01' AS DATETIME) ELSE StartDate END,
        COALESCE(NextStartDate, CAST('9999-12-31' AS DATETIME)),
        StandardCost
    FROM RawCost;

    CREATE TABLE #ListPriceIntervals (
        ProductID     INT            NOT NULL,
        EffectiveFrom DATETIME       NOT NULL,
        EffectiveTo   DATETIME       NOT NULL,
        ListPrice     DECIMAL(18,4)  NOT NULL,
        PRIMARY KEY CLUSTERED (ProductID, EffectiveFrom, EffectiveTo)
    );

    ;WITH RawPrice AS (
        SELECT
            plp.ProductID,
            plp.StartDate,
            plp.ListPrice,
            ROW_NUMBER() OVER (PARTITION BY plp.ProductID ORDER BY plp.StartDate) AS SeqNo,
            LEAD(plp.StartDate) OVER (PARTITION BY plp.ProductID ORDER BY plp.StartDate) AS NextStartDate
        FROM AdventureWorks2025.Production.ProductListPriceHistory plp
    )
    INSERT INTO #ListPriceIntervals (ProductID, EffectiveFrom, EffectiveTo, ListPrice)
    SELECT
        ProductID,
        CASE WHEN SeqNo = 1 THEN CAST('1900-01-01' AS DATETIME) ELSE StartDate END,
        COALESCE(NextStartDate, CAST('9999-12-31' AS DATETIME)),
        ListPrice
    FROM RawPrice;

    INSERT INTO bi.FactSales (
        SalesOrderDetailID, SalesOrderID, OrderDateKey, ProductKey, CustomerKey,
        SalesPersonKey, TerritoryKey, ChannelKey, PromotionKey,
        OrderQty, UnitPrice, ListPriceAtSale, UnitPriceDiscountPct, UnitStandardCost,
        GrossAmount, DiscountAmount, NetSalesAmount, COGSAmount,
        AllocatedFreight, AllocatedTax, GrossProfit, OperatingProfit, CostSourceFlag
    )
    SELECT
        sod.SalesOrderDetailID,
        sod.SalesOrderID,
        CONVERT(INT, CONVERT(VARCHAR(8), soh.OrderDate, 112)) AS OrderDateKey,
        sod.ProductID AS ProductKey,
        soh.CustomerID AS CustomerKey,
        COALESCE(soh.SalesPersonID, -1) AS SalesPersonKey,
        COALESCE(soh.TerritoryID, -1) AS TerritoryKey,
        CASE WHEN soh.OnlineOrderFlag = 1 THEN CAST(2 AS TINYINT) ELSE CAST(1 AS TINYINT) END AS ChannelKey,
        COALESCE(sod.SpecialOfferID, 1) AS PromotionKey,
        sod.OrderQty,
        CAST(sod.UnitPrice AS DECIMAL(18,4)) AS UnitPrice,
        CAST(COALESCE(lpi.ListPrice, p.ListPrice, sod.UnitPrice) AS DECIMAL(18,4)) AS ListPriceAtSale,
        CAST(COALESCE(sod.UnitPriceDiscount, 0) AS DECIMAL(9,4)) AS UnitPriceDiscountPct,
        CAST(COALESCE(ci.StandardCost, p.StandardCost, 0) AS DECIMAL(18,4)) AS UnitStandardCost,
        CAST(sod.UnitPrice * sod.OrderQty AS DECIMAL(18,4)) AS GrossAmount,
        CAST(sod.UnitPrice * COALESCE(sod.UnitPriceDiscount, 0) * sod.OrderQty AS DECIMAL(18,4)) AS DiscountAmount,
        CAST(sod.LineTotal AS DECIMAL(18,4)) AS NetSalesAmount,
        CAST(COALESCE(ci.StandardCost, p.StandardCost, 0) * sod.OrderQty AS DECIMAL(18,4)) AS COGSAmount,
        CAST(COALESCE(soh.Freight * (sod.LineTotal / NULLIF(soh.SubTotal, 0)), 0) AS DECIMAL(18,4)) AS AllocatedFreight,
        CAST(COALESCE(soh.TaxAmt  * (sod.LineTotal / NULLIF(soh.SubTotal, 0)), 0) AS DECIMAL(18,4)) AS AllocatedTax,
        CAST(sod.LineTotal - (COALESCE(ci.StandardCost, p.StandardCost, 0) * sod.OrderQty) AS DECIMAL(18,4)) AS GrossProfit,
        CAST(
            sod.LineTotal
            - (COALESCE(ci.StandardCost, p.StandardCost, 0) * sod.OrderQty)
            - COALESCE(soh.Freight * (sod.LineTotal / NULLIF(soh.SubTotal, 0)), 0)
            AS DECIMAL(18,4)
        ) AS OperatingProfit,
        CASE WHEN ci.ProductID IS NOT NULL THEN 'PCH_Intervalo' ELSE 'Fallback_Prod' END AS CostSourceFlag
    FROM AdventureWorks2025.Sales.SalesOrderDetail sod
    INNER JOIN AdventureWorks2025.Sales.SalesOrderHeader soh
        ON sod.SalesOrderID = soh.SalesOrderID
    INNER JOIN AdventureWorks2025.Production.Product p
        ON sod.ProductID = p.ProductID
    LEFT JOIN #CostIntervals ci
        ON sod.ProductID = ci.ProductID
       AND soh.OrderDate >= ci.EffectiveFrom
       AND soh.OrderDate <  ci.EffectiveTo
    LEFT JOIN #ListPriceIntervals lpi
        ON sod.ProductID = lpi.ProductID
       AND soh.OrderDate >= lpi.EffectiveFrom
       AND soh.OrderDate <  lpi.EffectiveTo
    OPTION (MAXDOP 1, MAX_GRANT_PERCENT = 10);

    -- =========================================================================
    -- 9. Carga de bi.FactSalesQuota (163 filas exactas alineadas a fechas de cuota)
    -- =========================================================================
    ;WITH QuotaIntervals AS (
        SELECT
            q.BusinessEntityID AS SalesPersonKey,
            CAST(q.QuotaDate AS DATE) AS PeriodStartDate,
            COALESCE(
                DATEADD(DAY, -1, LEAD(CAST(q.QuotaDate AS DATE)) OVER (PARTITION BY q.BusinessEntityID ORDER BY q.QuotaDate)),
                CAST('2025-05-29' AS DATE)
            ) AS PeriodEndDate,
            q.SalesQuota
        FROM AdventureWorks2025.Sales.SalesPersonQuotaHistory q
    )
    INSERT INTO bi.FactSalesQuota (
        QuotaDateKey, SalesPersonKey, TerritoryKey, PeriodStartDate, PeriodEndDate, SalesQuota
    )
    SELECT
        CONVERT(INT, CONVERT(VARCHAR(8), qi.PeriodStartDate, 112)) AS QuotaDateKey,
        qi.SalesPersonKey,
        COALESCE(
            sp.TerritoryID,
            CASE
                WHEN e.JobTitle LIKE '%North American%' THEN -10
                WHEN e.JobTitle LIKE '%Pacific%'        THEN -20
                WHEN e.JobTitle LIKE '%European%'       THEN -30
                ELSE -1
            END
        ) AS TerritoryKey,
        qi.PeriodStartDate,
        qi.PeriodEndDate,
        CAST(qi.SalesQuota AS DECIMAL(18,4))
    FROM QuotaIntervals qi
    INNER JOIN AdventureWorks2025.Sales.SalesPerson sp
        ON qi.SalesPersonKey = sp.BusinessEntityID
    INNER JOIN AdventureWorks2025.HumanResources.Employee e
        ON sp.BusinessEntityID = e.BusinessEntityID;

    -- =========================================================================
    -- 10. Aserciones de Calidad Post-Carga (Fail-fast si hay duplicados o NULL)
    -- =========================================================================
    DECLARE @ExpectedLines INT = (SELECT COUNT(*) FROM AdventureWorks2025.Sales.SalesOrderDetail);
    DECLARE @LoadedLines   INT = (SELECT COUNT(*) FROM bi.FactSales);
    DECLARE @DistinctLines INT = (SELECT COUNT(DISTINCT SalesOrderDetailID) FROM bi.FactSales);

    IF @LoadedLines <> @ExpectedLines OR @DistinctLines <> @ExpectedLines
    BEGIN
        ;THROW 51001, 'Error de integridad: discrepancia o duplicidad detectada en bi.FactSales respecto a SalesOrderDetail.', 1;
    END;

    IF EXISTS (
        SELECT 1 FROM bi.FactSales
        WHERE OrderDateKey IS NULL OR ProductKey IS NULL OR CustomerKey IS NULL
           OR SalesPersonKey IS NULL OR UnitStandardCost IS NULL OR OperatingProfit IS NULL
    )
    BEGIN
        ;THROW 51002, 'Error de calidad: se detectaron valores NULL en columnas críticas de bi.FactSales.', 1;
    END;

    COMMIT TRANSACTION;
    PRINT 'Carga ETL completada exitosamente. Filas cargadas en bi.FactSales: ' + CAST(@LoadedLines AS VARCHAR(20));
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    ;THROW;
END CATCH;
GO
