/*
===============================================================================
  Adventure Works Cycles - Data Mart Analítico de Rentabilidad, Cuotas y Churn
  Archivo: 01_DDL_Create_DataMart.sql
  Motor:   SQL Server 2025 (Instancia .\TABULAR)
  Modelo:  Esquema Estrella (Star Schema) puro para consumo en Power BI
           - Relaciones estrictamente 1:N unidireccionales (Dimensiones -> Hechos)
           - Llaves foráneas NOT NULL (uso de miembros desconocidos -1)
           - Índices de cobertura orientados a eficiencia en planes de ejecución
===============================================================================
*/

USE master;
GO

IF DB_ID(N'AdventureWorks_BI_DM') IS NULL
BEGIN
    CREATE DATABASE [AdventureWorks_BI_DM];
END;
GO

USE [AdventureWorks_BI_DM];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = N'bi')
BEGIN
    EXEC(N'CREATE SCHEMA [bi];');
END;
GO

-- =============================================================================
-- 1. Limpieza idempotente (Fact tables primero por integridad referencial)
-- =============================================================================
DROP TABLE IF EXISTS bi.FactSalesQuota;
DROP TABLE IF EXISTS bi.FactSales;
DROP TABLE IF EXISTS bi.DimCustomer;
DROP TABLE IF EXISTS bi.DimProduct;
DROP TABLE IF EXISTS bi.DimSpecialOffer;
DROP TABLE IF EXISTS bi.DimSalesPerson;
DROP TABLE IF EXISTS bi.DimTerritory;
DROP TABLE IF EXISTS bi.DimChannel;
DROP TABLE IF EXISTS bi.DimDate;
GO

-- =============================================================================
-- 2. Dimensiones Conformadas y Desnormalizadas (Sin Copo de Nieve)
-- =============================================================================

CREATE TABLE bi.DimDate (
    DateKey               INT          NOT NULL,
    FullDate              DATE         NOT NULL,
    CalendarYear          SMALLINT     NOT NULL,
    CalendarQuarter       TINYINT      NOT NULL,
    CalendarQuarterLabel  VARCHAR(10)  NOT NULL,
    MonthNumber           TINYINT      NOT NULL,
    MonthNameEs           VARCHAR(15)  NOT NULL,
    YearMonth             VARCHAR(7)   NOT NULL,
    YearMonthSort         INT          NOT NULL,
    FiscalYearCode        VARCHAR(6)   NOT NULL,
    FiscalQuarterNum      TINYINT      NOT NULL,
    QuotaPeriodSeq        SMALLINT     NOT NULL,
    QuotaPeriodLabel      VARCHAR(30)  NOT NULL,
    CONSTRAINT PK_DimDate PRIMARY KEY CLUSTERED (DateKey),
    CONSTRAINT UQ_DimDate_FullDate UNIQUE NONCLUSTERED (FullDate)
);
GO

CREATE TABLE bi.DimChannel (
    ChannelKey            TINYINT      NOT NULL,
    ChannelName           VARCHAR(30)  NOT NULL,
    ChannelDescription    VARCHAR(100) NOT NULL,
    CONSTRAINT PK_DimChannel PRIMARY KEY CLUSTERED (ChannelKey)
);
GO

CREATE TABLE bi.DimTerritory (
    TerritoryKey          INT          NOT NULL,
    TerritoryName         VARCHAR(50)  NOT NULL,
    CountryRegionCode     VARCHAR(10)  NOT NULL,
    TerritoryGroup        VARCHAR(50)  NOT NULL,
    CONSTRAINT PK_DimTerritory PRIMARY KEY CLUSTERED (TerritoryKey)
);
GO

CREATE TABLE bi.DimSalesPerson (
    SalesPersonKey          INT            NOT NULL,
    SalesPersonName         VARCHAR(100)   NOT NULL,
    JobTitle                VARCHAR(60)    NOT NULL,
    LoginID                 VARCHAR(100)   NOT NULL,
    EmailAddress            VARCHAR(100)   NOT NULL,
    AssignedTerritoryName   VARCHAR(50)    NOT NULL,
    AssignedTerritoryGroup  VARCHAR(50)    NOT NULL,
    IsManager               BIT            NOT NULL,
    CommissionPct           DECIMAL(8,4)   NOT NULL,
    CurrentSalesQuota       DECIMAL(18,4)  NOT NULL,
    CONSTRAINT PK_DimSalesPerson PRIMARY KEY CLUSTERED (SalesPersonKey)
);
GO

CREATE TABLE bi.DimSpecialOffer (
    PromotionKey          INT           NOT NULL,
    OfferDescription      VARCHAR(100)  NOT NULL,
    OfferType             VARCHAR(50)   NOT NULL,
    OfferCategory         VARCHAR(50)   NOT NULL,
    DiscountPct           DECIMAL(8,4)  NOT NULL,
    IsDiscountApplied     BIT           NOT NULL,
    CONSTRAINT PK_DimSpecialOffer PRIMARY KEY CLUSTERED (PromotionKey)
);
GO

CREATE TABLE bi.DimProduct (
    ProductKey            INT            NOT NULL,
    ProductNumber         VARCHAR(30)    NOT NULL,
    ProductName           VARCHAR(100)   NOT NULL,
    CategoryName          VARCHAR(50)    NOT NULL,
    SubcategoryName       VARCHAR(50)    NOT NULL,
    ModelName             VARCHAR(50)    NOT NULL,
    ProductLineCode       VARCHAR(10)    NOT NULL,
    ProductLineName       VARCHAR(30)    NOT NULL,
    ClassName             VARCHAR(20)    NOT NULL,
    StyleName             VARCHAR(20)    NOT NULL,
    ColorName             VARCHAR(20)    NOT NULL,
    CurrentListPrice      DECIMAL(18,4)  NOT NULL,
    CurrentStandardCost   DECIMAL(18,4)  NOT NULL,
    IsManufactured        BIT            NOT NULL,
    IsDiscontinued        BIT            NOT NULL,
    CONSTRAINT PK_DimProduct PRIMARY KEY CLUSTERED (ProductKey)
);
GO

CREATE TABLE bi.DimCustomer (
    CustomerKey             INT            NOT NULL,
    CustomerType            VARCHAR(25)    NOT NULL,
    StoreID                 INT            NOT NULL,
    CustomerName            VARCHAR(100)   NOT NULL,
    BusinessTypeCode        VARCHAR(10)    NOT NULL,
    BusinessTypeName        VARCHAR(40)    NOT NULL,
    Specialty               VARCHAR(30)    NOT NULL,
    AnnualSalesDeclared     DECIMAL(18,2)  NOT NULL,
    AnnualRevenueDeclared   DECIMAL(18,2)  NOT NULL,
    NumberEmployees         INT            NOT NULL,
    YearOpened              SMALLINT       NOT NULL,
    AssignedSalesPersonKey  INT            NOT NULL,
    AssignedTerritoryName   VARCHAR(50)    NOT NULL,
    AssignedTerritoryGroup  VARCHAR(50)    NOT NULL,
    CONSTRAINT PK_DimCustomer PRIMARY KEY CLUSTERED (CustomerKey)
);
GO

-- =============================================================================
-- 3. Tablas de Hechos (Fact Tables)
-- =============================================================================

CREATE TABLE bi.FactSales (
    SalesOrderDetailID    INT            NOT NULL,
    SalesOrderID          INT            NOT NULL,
    OrderDateKey          INT            NOT NULL,
    ProductKey            INT            NOT NULL,
    CustomerKey           INT            NOT NULL,
    SalesPersonKey        INT            NOT NULL,
    TerritoryKey          INT            NOT NULL,
    ChannelKey            TINYINT        NOT NULL,
    PromotionKey          INT            NOT NULL,
    OrderQty              SMALLINT       NOT NULL,
    UnitPrice             DECIMAL(18,4)  NOT NULL,
    ListPriceAtSale       DECIMAL(18,4)  NOT NULL,
    UnitPriceDiscountPct  DECIMAL(9,4)   NOT NULL,
    UnitStandardCost      DECIMAL(18,4)  NOT NULL,
    GrossAmount           DECIMAL(18,4)  NOT NULL,
    DiscountAmount        DECIMAL(18,4)  NOT NULL,
    NetSalesAmount        DECIMAL(18,4)  NOT NULL,
    COGSAmount            DECIMAL(18,4)  NOT NULL,
    AllocatedFreight      DECIMAL(18,4)  NOT NULL,
    AllocatedTax          DECIMAL(18,4)  NOT NULL,
    GrossProfit           DECIMAL(18,4)  NOT NULL,
    OperatingProfit       DECIMAL(18,4)  NOT NULL,
    CostSourceFlag        VARCHAR(20)    NOT NULL,
    CONSTRAINT PK_FactSales PRIMARY KEY CLUSTERED (SalesOrderDetailID),
    CONSTRAINT FK_FactSales_DimDate         FOREIGN KEY (OrderDateKey)   REFERENCES bi.DimDate (DateKey),
    CONSTRAINT FK_FactSales_DimProduct      FOREIGN KEY (ProductKey)     REFERENCES bi.DimProduct (ProductKey),
    CONSTRAINT FK_FactSales_DimCustomer     FOREIGN KEY (CustomerKey)    REFERENCES bi.DimCustomer (CustomerKey),
    CONSTRAINT FK_FactSales_DimSalesPerson  FOREIGN KEY (SalesPersonKey) REFERENCES bi.DimSalesPerson (SalesPersonKey),
    CONSTRAINT FK_FactSales_DimTerritory    FOREIGN KEY (TerritoryKey)   REFERENCES bi.DimTerritory (TerritoryKey),
    CONSTRAINT FK_FactSales_DimChannel      FOREIGN KEY (ChannelKey)     REFERENCES bi.DimChannel (ChannelKey),
    CONSTRAINT FK_FactSales_DimSpecialOffer FOREIGN KEY (PromotionKey)   REFERENCES bi.DimSpecialOffer (PromotionKey)
);
GO

CREATE TABLE bi.FactSalesQuota (
    QuotaKey              INT            IDENTITY(1,1) NOT NULL,
    QuotaDateKey          INT            NOT NULL,
    SalesPersonKey        INT            NOT NULL,
    TerritoryKey          INT            NOT NULL,
    PeriodStartDate       DATE           NOT NULL,
    PeriodEndDate         DATE           NOT NULL,
    SalesQuota            DECIMAL(18,4)  NOT NULL,
    CONSTRAINT PK_FactSalesQuota PRIMARY KEY CLUSTERED (QuotaKey),
    CONSTRAINT UQ_FactSalesQuota_Grain UNIQUE NONCLUSTERED (SalesPersonKey, QuotaDateKey),
    CONSTRAINT FK_FactSalesQuota_DimDate        FOREIGN KEY (QuotaDateKey)   REFERENCES bi.DimDate (DateKey),
    CONSTRAINT FK_FactSalesQuota_DimSalesPerson FOREIGN KEY (SalesPersonKey) REFERENCES bi.DimSalesPerson (SalesPersonKey),
    CONSTRAINT FK_FactSalesQuota_DimTerritory   FOREIGN KEY (TerritoryKey)   REFERENCES bi.DimTerritory (TerritoryKey)
);
GO

-- =============================================================================
-- 4. Índices Analíticos y de Cobertura (Eficiencia en Planes de Ejecución)
-- =============================================================================

CREATE NONCLUSTERED INDEX IX_FactSales_OrderDate_Product
    ON bi.FactSales (OrderDateKey, ProductKey, ChannelKey)
    INCLUDE (GrossAmount, DiscountAmount, NetSalesAmount, COGSAmount, AllocatedFreight, GrossProfit, OperatingProfit, OrderQty);
GO

CREATE NONCLUSTERED INDEX IX_FactSales_SalesPerson_Date
    ON bi.FactSales (SalesPersonKey, OrderDateKey)
    INCLUDE (TerritoryKey, NetSalesAmount, OperatingProfit, OrderQty);
GO

CREATE NONCLUSTERED INDEX IX_FactSales_Customer_Date
    ON bi.FactSales (CustomerKey, OrderDateKey)
    INCLUDE (SalesOrderID, NetSalesAmount, OperatingProfit, GrossAmount, DiscountAmount);
GO

CREATE NONCLUSTERED INDEX IX_FactSales_Territory_Channel
    ON bi.FactSales (TerritoryKey, ChannelKey, OrderDateKey)
    INCLUDE (NetSalesAmount, COGSAmount, AllocatedFreight, OperatingProfit);
GO

CREATE NONCLUSTERED INDEX IX_DimCustomer_Type_Store
    ON bi.DimCustomer (CustomerType, AssignedSalesPersonKey)
    INCLUDE (StoreID, CustomerName, BusinessTypeName, Specialty, AssignedTerritoryGroup);
GO

CREATE NONCLUSTERED INDEX IX_DimProduct_Line_Category
    ON bi.DimProduct (ProductLineName, CategoryName, SubcategoryName)
    INCLUDE (ProductName, CurrentStandardCost, CurrentListPrice);
GO
