-- Eliminar primero la tabla de hechos
DROP TABLE IF EXISTS [dbo].[dimfactVentas];
GO

-- Eliminar las tablas de dimensiones en orden lógico de dependencias
DROP TABLE IF EXISTS [dbo].[dimProductos];
DROP TABLE IF EXISTS [dbo].[dimSubCategorias];
DROP TABLE IF EXISTS [dbo].[dimModelo];
DROP TABLE IF EXISTS [dbo].[dimFechas];
DROP TABLE IF EXISTS [dbo].[dimClientes];
DROP TABLE IF EXISTS [dbo].[dimCategorias];
GO

---------------------------------
--Creacion de Tablas 
---------------------------------
--Tabla: dimClientes
create table dimClientes(
	ClienteID int primary key,
	Cliente varchar(50) not null,
	Tipo char(2) not null
)
go
---------------------------------
--Tabla: dimCategorias
create table dimCategorias(
	CategoriaID int primary key,
	Categoria varchar(50) not null
)
go
---------------------------------
--Tabla: dimSubCategorias
create table dimSubCategorias(
	SubCategoriaID int primary key,
	CategoriaID int,
	SubCategoria varchar(50) not null
)
go
---------------------------------
--Tabla: dimModelos
create table dimModelo(
	ModeloID int primary key,
	Modelo varchar(50) not null,
)
go
---------------------------------
--Tabla: dimProductos
create table dimProductos(
	ProductosID int primary key,
	Productos varchar(50) not null,
	SubCategoriaID int, 
	ModeloID int
)
go
---------------------------------
--Tabla: dimFechas
create table dimFechas(
	FechaID int primary key,
	Año smallint not null, 
	Trimestre varchar (12) not null,
	Mes varchar (12) not null,
	Fecha date not null
)
go
CREATE TABLE dbo.dimfactVentas (
    FactVentaID INT IDENTITY(1,1) PRIMARY KEY, -- Clave primaria única por fila
    VentaID INT NOT NULL,                     -- SalesOrderID (ahora sí puede repetirse)
    ClienteID INT NOT NULL, 
    ProductoID INT NOT NULL,
    FechaID INT NOT NULL,
    Cantidad SMALLINT NOT NULL,
    PrecioUnitario MONEY NOT NULL,
    Descuento MONEY NOT NULL,
    DescuentoTotal MONEY NOT NULL
);
GO
---------------------------
--Carga de Datos 
---------------------------
USE Descuentos5to;
GO

----------------------------------------------------------------------
-- 1. dimCategorias (4 filas)
----------------------------------------------------------------------
INSERT INTO Descuentos5to.dbo.dimCategorias (CategoriaID, Categoria)
SELECT 
    ProductCategoryID,
    Name
FROM AdventureWorks2025.Production.ProductCategory;
GO

----------------------------------------------------------------------
-- 2. dimSubCategorias (37 filas)
----------------------------------------------------------------------
INSERT INTO Descuentos5to.dbo.dimSubCategorias (SubCategoriaID, CategoriaID, SubCategoria)
SELECT 
    ProductSubcategoryID,
    ProductCategoryID,
    Name
FROM AdventureWorks2025.Production.ProductSubcategory;
GO

----------------------------------------------------------------------
-- 3. dimModelo (128 filas)
----------------------------------------------------------------------
INSERT INTO Descuentos5to.dbo.dimModelo (ModeloID, Modelo)
SELECT 
    ProductModelID,
    Name
FROM AdventureWorks2025.Production.ProductModel;
GO

----------------------------------------------------------------------
-- 4. dimProductos (295 filas)
----------------------------------------------------------------------
INSERT INTO Descuentos5to.dbo.dimProductos (ProductosID, Productos, SubCategoriaID, ModeloID)
SELECT 
    ProductID,
    Name,
    ProductSubcategoryID,
    ProductModelID
FROM AdventureWorks2025.Production.Product
WHERE ProductSubcategoryID IS NOT NULL;
GO

----------------------------------------------------------------------
-- 5. dimClientes (635 filas)
----------------------------------------------------------------------
INSERT INTO Descuentos5to.dbo.dimClientes (ClienteID, Cliente, Tipo)
SELECT DISTINCT
    c.CustomerID AS ClienteID,
    LEFT(s.Name, 50) AS Cliente,
    'TI' AS Tipo
FROM AdventureWorks2025.Sales.Customer c
INNER JOIN AdventureWorks2025.Sales.Store s 
    ON c.StoreID = s.BusinessEntityID
INNER JOIN AdventureWorks2025.Sales.SalesOrderHeader soh
    ON c.CustomerID = soh.CustomerID;
GO

----------------------------------------------------------------------
-- 6. dimFechas (1461 filas)
----------------------------------------------------------------------
SET LANGUAGE Spanish;
GO

DECLARE @FechaInicio DATE = '2022-01-01';
DECLARE @FechaFin DATE = '2025-12-31';

WITH GeneradorFechas AS (
    SELECT @FechaInicio AS Fecha
    UNION ALL
    SELECT DATEADD(DAY, 1, Fecha)
    FROM GeneradorFechas
    WHERE Fecha < @FechaFin
)
INSERT INTO Descuentos5to.dbo.dimFechas (FechaID, Año, Trimestre, Mes, Fecha)
SELECT 
    CONVERT(INT, CONVERT(VARCHAR(8), Fecha, 112)) AS FechaID,
    CAST(YEAR(Fecha) AS SMALLINT) AS Año,
    CAST('Trimestre ' + CAST(DATEPART(QUARTER, Fecha) AS VARCHAR(1)) AS VARCHAR(12)) AS Trimestre,
    CAST(LOWER(DATENAME(MONTH, Fecha)) AS VARCHAR(12)) AS Mes,
    Fecha
FROM GeneradorFechas
OPTION (MAXRECURSION 1500);
GO

----------------------------------------------------------------------
-- 7. dimfactVentas (60,919 filas)
----------------------------------------------------------------------
USE Descuentos5to;
GO

-- 1. Vaciar la tabla de hechos
DELETE FROM dbo.dimfactVentas;
GO

-- 2. Cargar las 60,919 filas exactas
INSERT INTO Descuentos5to.dbo.dimfactVentas (
    ClienteID,
    ProductoID,
    FechaID,
    Cantidad,
    PrecioUnitario,
    Descuento,
    DescuentoTotal,
    VentaID
)
SELECT 
    soh.CustomerID AS ClienteID,
    sod.ProductID AS ProductoID,
    CONVERT(INT, CONVERT(VARCHAR(8), soh.OrderDate, 112)) AS FechaID,
    sod.OrderQty AS Cantidad,
    sod.UnitPrice AS PrecioUnitario,
    CAST(sod.UnitPrice * sod.UnitPriceDiscount AS MONEY) AS Descuento,
    CAST((sod.UnitPrice * sod.UnitPriceDiscount) * sod.OrderQty AS MONEY) AS DescuentoTotal,
    soh.SalesOrderID AS VentaID
FROM AdventureWorks2025.Sales.SalesOrderHeader soh
INNER JOIN AdventureWorks2025.Sales.SalesOrderDetail sod 
    ON soh.SalesOrderID = sod.SalesOrderID
WHERE soh.OnlineOrderFlag = 0; -- Ventas por canal / tienda (exactamente 60,919 líneas)
GO

---- 1. Vaciar la tabla de hechos primero (hija de todas)
DELETE FROM dbo.dimfactVentas; 

---- 2. Vaciar dimensiones directas e intermedias
DELETE FROM dbo.dimClientes;
DELETE FROM dbo.dimFechas;
DELETE FROM dbo.dimProductos;

---- 3. Vaciar dimensiones padre
DELETE FROM dbo.dimModelo;     
DELETE FROM dbo.dimSubCategorias;
DELETE FROM dbo.dimCategorias;
GO


-- 1. Si la tabla ya existe, eliminarla para recrearla con la estructura correcta
IF OBJECT_ID('dbo.dimfactVentas', 'U') IS NOT NULL
    DROP TABLE dbo.dimfactVentas;
GO

-- 2. Crear la tabla con una clave primaria surrogate (autoincremental)
CREATE TABLE dbo.dimfactVentas (
    FactVentaID INT IDENTITY(1,1) PRIMARY KEY, -- Clave primaria única por cada fila de detalle
    VentaID INT NOT NULL,                     -- SalesOrderID (se puede repetir por pedido)
    ClienteID INT NOT NULL,
    ProductoID INT NOT NULL,
    FechaID INT NOT NULL,
    Cantidad SMALLINT NOT NULL,
    PrecioUnitario MONEY NOT NULL,
    Descuento MONEY NOT NULL,
    DescuentoTotal MONEY NOT NULL
);
GO

USE Descuentos5to;
GO

UPDATE dbo.dimCategorias SET Categoria = 'Bicicletas' WHERE Categoria = 'Bikes';
UPDATE dbo.dimCategorias SET Categoria = 'Componentes' WHERE Categoria = 'Components';
UPDATE dbo.dimCategorias SET Categoria = 'Ropa' WHERE Categoria = 'Clothing';
UPDATE dbo.dimCategorias SET Categoria = 'Accesorios' WHERE Categoria = 'Accessories';
GO