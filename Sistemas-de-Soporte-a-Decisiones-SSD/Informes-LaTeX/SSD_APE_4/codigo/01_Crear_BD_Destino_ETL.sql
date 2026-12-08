/*
===============================================================================
  APE - Servicios de SQL Server: Integration Services (SSIS)
  Base de datos origen:  AdventureWorksDW2025 (DESTROYER\MULTIDIMENSIONAL)
  Base de datos destino: AdventureWorksDW_ETL_APE (DESTROYER\MULTIDIMENSIONAL)
  Archivo: 01_Crear_BD_Destino_ETL.sql
===============================================================================
*/

USE master;
GO

IF DB_ID(N'AdventureWorksDW_ETL_APE') IS NULL
BEGIN
    CREATE DATABASE [AdventureWorksDW_ETL_APE];
END;
GO

USE [AdventureWorksDW_ETL_APE];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

DROP TABLE IF EXISTS dbo.ETL_AuditoriaCarga;
DROP TABLE IF EXISTS dbo.FactResumenAnualTerritorio;
DROP TABLE IF EXISTS dbo.FactVentasInternet_MargenModerado;
DROP TABLE IF EXISTS dbo.FactVentasInternet_MargenAlto;
DROP TABLE IF EXISTS dbo.DimCliente;
DROP TABLE IF EXISTS dbo.DimProducto;
DROP TABLE IF EXISTS dbo.DimTerritorio;
GO

CREATE TABLE dbo.DimTerritorio (
    TerritoryKey INT          NOT NULL PRIMARY KEY,
    Region       NVARCHAR(50) NOT NULL,
    Pais         NVARCHAR(50) NOT NULL,
    Grupo        NVARCHAR(50) NOT NULL
);
GO

CREATE TABLE dbo.DimProducto (
    ProductKey     INT            NOT NULL PRIMARY KEY,
    CodigoProducto NVARCHAR(30)   NOT NULL,
    Producto       NVARCHAR(100)  NOT NULL,
    Categoria      NVARCHAR(50)   NOT NULL,
    Subcategoria   NVARCHAR(50)   NOT NULL,
    Color          NVARCHAR(25)   NOT NULL,
    CostoEstandar  DECIMAL(18,4)  NOT NULL,
    PrecioLista    DECIMAL(18,4)  NOT NULL,
    MargenTeorico  DECIMAL(18,4)  NOT NULL,
    SegmentoPrecio NVARCHAR(20)   NOT NULL
);
GO

CREATE TABLE dbo.DimCliente (
    CustomerKey     INT            NOT NULL PRIMARY KEY,
    NombreCompleto  NVARCHAR(160)  NOT NULL,
    Genero          NVARCHAR(15)   NOT NULL,
    Ciudad          NVARCHAR(50)   NOT NULL,
    Pais            NVARCHAR(50)   NOT NULL,
    IngresoAnual    DECIMAL(18,2)  NOT NULL,
    SegmentoIngreso NVARCHAR(20)   NOT NULL
);
GO

CREATE TABLE dbo.FactVentasInternet_MargenAlto (
    SalesOrderNumber     NVARCHAR(25)  NOT NULL,
    SalesOrderLineNumber TINYINT       NOT NULL,
    OrderDateKey         INT           NOT NULL,
    Anio                 SMALLINT      NOT NULL,
    ProductKey           INT           NOT NULL,
    CustomerKey          INT           NOT NULL,
    TerritoryKey         INT           NOT NULL,
    Cantidad             SMALLINT      NOT NULL,
    MontoVenta           DECIMAL(18,4) NOT NULL,
    CostoTotal           DECIMAL(18,4) NOT NULL,
    Impuesto             DECIMAL(18,4) NOT NULL,
    Flete                DECIMAL(18,4) NOT NULL,
    UtilidadBruta        DECIMAL(18,4) NOT NULL,
    MargenPorcentaje     DECIMAL(10,4) NOT NULL,
    FechaCargaETL        DATETIME      NOT NULL,
    CONSTRAINT PK_FactVentasAlto PRIMARY KEY CLUSTERED (SalesOrderNumber, SalesOrderLineNumber),
    CONSTRAINT FK_FactAlto_Territorio FOREIGN KEY (TerritoryKey) REFERENCES dbo.DimTerritorio (TerritoryKey),
    CONSTRAINT FK_FactAlto_Producto   FOREIGN KEY (ProductKey)   REFERENCES dbo.DimProducto (ProductKey),
    CONSTRAINT FK_FactAlto_Cliente    FOREIGN KEY (CustomerKey)  REFERENCES dbo.DimCliente (CustomerKey)
);
GO

CREATE TABLE dbo.FactVentasInternet_MargenModerado (
    SalesOrderNumber     NVARCHAR(25)  NOT NULL,
    SalesOrderLineNumber TINYINT       NOT NULL,
    OrderDateKey         INT           NOT NULL,
    Anio                 SMALLINT      NOT NULL,
    ProductKey           INT           NOT NULL,
    CustomerKey          INT           NOT NULL,
    TerritoryKey         INT           NOT NULL,
    Cantidad             SMALLINT      NOT NULL,
    MontoVenta           DECIMAL(18,4) NOT NULL,
    CostoTotal           DECIMAL(18,4) NOT NULL,
    Impuesto             DECIMAL(18,4) NOT NULL,
    Flete                DECIMAL(18,4) NOT NULL,
    UtilidadBruta        DECIMAL(18,4) NOT NULL,
    MargenPorcentaje     DECIMAL(10,4) NOT NULL,
    FechaCargaETL        DATETIME      NOT NULL,
    CONSTRAINT PK_FactVentasMod PRIMARY KEY CLUSTERED (SalesOrderNumber, SalesOrderLineNumber),
    CONSTRAINT FK_FactMod_Territorio FOREIGN KEY (TerritoryKey) REFERENCES dbo.DimTerritorio (TerritoryKey),
    CONSTRAINT FK_FactMod_Producto   FOREIGN KEY (ProductKey)   REFERENCES dbo.DimProducto (ProductKey),
    CONSTRAINT FK_FactMod_Cliente    FOREIGN KEY (CustomerKey)  REFERENCES dbo.DimCliente (CustomerKey)
);
GO

CREATE TABLE dbo.FactResumenAnualTerritorio (
    Anio          SMALLINT      NOT NULL,
    TerritoryKey  INT           NOT NULL,
    TotalLineas   BIGINT        NOT NULL,
    TotalUnidades BIGINT        NOT NULL,
    VentasTotales DECIMAL(18,4) NOT NULL,
    CostoTotal    DECIMAL(18,4) NOT NULL,
    UtilidadTotal DECIMAL(18,4) NOT NULL,
    CONSTRAINT PK_FactResumenAnual PRIMARY KEY CLUSTERED (Anio, TerritoryKey),
    CONSTRAINT FK_Resumen_Territorio FOREIGN KEY (TerritoryKey) REFERENCES dbo.DimTerritorio (TerritoryKey)
);
GO

CREATE TABLE dbo.ETL_AuditoriaCarga (
    AuditoriaID           INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
    PaqueteNombre         NVARCHAR(100)     NOT NULL,
    FechaEjecucion        DATETIME          NOT NULL DEFAULT GETDATE(),
    FilasTerritorio       INT               NOT NULL,
    FilasProducto         INT               NOT NULL,
    FilasCliente          INT               NOT NULL,
    FilasVentasMargenAlto INT               NOT NULL,
    FilasVentasMargenMod  INT               NOT NULL,
    FilasResumenAnual     INT               NOT NULL,
    Estado                NVARCHAR(20)      NOT NULL
);
GO

PRINT 'Base de datos AdventureWorksDW_ETL_APE y tablas destino creadas correctamente.';
GO
