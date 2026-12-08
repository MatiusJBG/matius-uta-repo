-- ==============================================================
-- 1. CREACIÓN DE LA BASE DE DATOS
-- ==============================================================
USE master;
GO

IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'PuntoVentaDB')
BEGIN
    CREATE DATABASE [PuntoVentaDB];
END
GO

USE [PuntoVentaDB];
GO

-- ==============================================================
-- 2. CREACIÓN DE TABLAS CATÁLOGO (Normalización)
-- ==============================================================

-- Tabla de Métodos de Pago
CREATE TABLE [PaymentMethods](
    [PaymentMethodId] [tinyint] NOT NULL PRIMARY KEY,
    [Name] [nvarchar](50) NOT NULL
);
GO

-- Tabla de Estados de Venta
CREATE TABLE [SaleStatuses](
    [StatusId] [tinyint] NOT NULL PRIMARY KEY,
    [Name] [nvarchar](50) NOT NULL
);
GO

-- ==============================================================
-- 3. CREACIÓN DE TABLAS PRINCIPALES (Maestros)
-- ==============================================================

CREATE TABLE [Customers](
    [CustomerId] [int] IDENTITY(1,1) NOT NULL PRIMARY KEY,
    [DocumentNumber] [nvarchar](20) NOT NULL DEFAULT (N''),
    [FirstName] [nvarchar](100) NOT NULL,
    [LastName] [nvarchar](100) NOT NULL,
    [Phone] [nvarchar](20) NULL,
    [Email] [nvarchar](150) NULL,
    [Address] [nvarchar](200) NULL,
    [City] [nvarchar](100) NULL
);
GO

CREATE TABLE [Products](
    [ProductId] [int] IDENTITY(1,1) NOT NULL PRIMARY KEY,
    [Name] [nvarchar](150) NOT NULL,
    [Price] [decimal](10, 2) NOT NULL,
    [Stock] [int] NOT NULL DEFAULT ((0))
);
GO

-- ==============================================================
-- 4. CREACIÓN DE TABLAS TRANSACCIONALES (Movimientos)
-- ==============================================================

CREATE TABLE [Sales](
    [SaleId] [int] IDENTITY(1,1) NOT NULL PRIMARY KEY,
    [CustomerId] [int] NOT NULL,
    [SaleDate] [datetime] NOT NULL DEFAULT (GETDATE()),
    [PaymentMethodId] [tinyint] NOT NULL,
    [StatusId] [tinyint] NOT NULL DEFAULT ((1)), -- 1 por defecto (Completada/Activa)
    [Subtotal] [decimal](10, 2) NOT NULL,
    [TaxAmount] [decimal](10, 2) NOT NULL,
    [Total] [decimal](10, 2) NOT NULL
);
GO

CREATE TABLE [SaleDetails](
    [SaleDetailId] [int] IDENTITY(1,1) NOT NULL PRIMARY KEY,
    [SaleId] [int] NOT NULL,
    [ProductId] [int] NOT NULL,
    [Quantity] [int] NOT NULL,
    [UnitPrice] [decimal](10, 2) NOT NULL,
    [Subtotal] AS ([Quantity] * [UnitPrice]) PERSISTED -- Calculado automáticamente
);
GO

-- ==============================================================
-- 5. RELACIONES (Llaves Foráneas - Integridad Referencial)
-- ==============================================================

ALTER TABLE [Sales] ADD CONSTRAINT [FK_Sales_Customers] 
    FOREIGN KEY([CustomerId]) REFERENCES [Customers] ([CustomerId]);
GO
ALTER TABLE [Sales] ADD CONSTRAINT [FK_Sales_PaymentMethods] 
    FOREIGN KEY([PaymentMethodId]) REFERENCES [PaymentMethods] ([PaymentMethodId]);
GO
ALTER TABLE [Sales] ADD CONSTRAINT [FK_Sales_SaleStatuses] 
    FOREIGN KEY([StatusId]) REFERENCES [SaleStatuses] ([StatusId]);
GO

ALTER TABLE [SaleDetails] ADD CONSTRAINT [FK_SaleDetails_Sales] 
    FOREIGN KEY([SaleId]) REFERENCES [Sales] ([SaleId]);
GO
ALTER TABLE [SaleDetails] ADD CONSTRAINT [FK_SaleDetails_Products] 
    FOREIGN KEY([ProductId]) REFERENCES [Products] ([ProductId]);
GO

-- ==============================================================
-- 6. REGLAS DE NEGOCIO (Constraints - Protegen los datos)
-- ==============================================================

-- Clientes: Reglas de Ecuador y formatos
ALTER TABLE [Customers] ADD CONSTRAINT [CK_Customers_DocumentNumber_Ecuador] CHECK ((NOT [DocumentNumber] like '%[^0-9]%' AND LEN([DocumentNumber])=(10)) OR [DocumentNumber] = '9999999999');
ALTER TABLE [Customers] ADD CONSTRAINT [CK_Customers_Phone_Ecuador] CHECK ([Phone] IS NULL OR (NOT [Phone] like '%[^0-9]%' AND LEN([Phone])>=(7) AND LEN([Phone])<=(10)));
ALTER TABLE [Customers] ADD CONSTRAINT [CK_Customers_Email_Format] CHECK ([Email] IS NULL OR [Email] like '%@%');
ALTER TABLE [Customers] ADD CONSTRAINT [CK_Customers_FirstName_NotEmpty] CHECK (LEN(TRIM([FirstName]))>(0));
ALTER TABLE [Customers] ADD CONSTRAINT [CK_Customers_LastName_NotEmpty] CHECK (LEN(TRIM([LastName]))>(0));
GO

-- Productos: Límites lógicos de inventario
ALTER TABLE [Products] ADD CONSTRAINT [CK_Products_Name_NotEmpty] CHECK (LEN(TRIM([Name]))>(0));
ALTER TABLE [Products] ADD CONSTRAINT [CK_Products_Price_Positive] CHECK ([Price]>(0) AND [Price]<=(1000000.00));
ALTER TABLE [Products] ADD CONSTRAINT [CK_Products_Stock_NonNegative] CHECK ([Stock]>=(0) AND [Stock]<=(100000));
GO

-- Ventas y Detalles: Reglas financieras y matemáticas
ALTER TABLE [SaleDetails] ADD CONSTRAINT [CK_SaleDetails_Quantity_Positive] CHECK ([Quantity]>(0));
ALTER TABLE [SaleDetails] ADD CONSTRAINT [CK_SaleDetails_UnitPrice_Positive] CHECK ([UnitPrice]>(0));
ALTER TABLE [Sales] ADD CONSTRAINT [CK_Sales_SaleDate_NotFuture] CHECK ([SaleDate]<=GETDATE());
ALTER TABLE [Sales] ADD CONSTRAINT [CK_Sales_Total_Calculation] CHECK (ABS([Total]-([Subtotal]+[TaxAmount]))<(0.01)); -- Tolerancia de decimales
ALTER TABLE [Sales] ADD CONSTRAINT [CK_Sales_Total_NonNegative] CHECK ([Total]>=(0) AND [Subtotal]>=(0) AND [TaxAmount]>=(0));
GO

-- ==============================================================
-- 7. ÍNDICES (Optimizan las búsquedas y la paginación de los Modales)
-- ==============================================================
-- Índice para buscar clientes rápido por apellido y cédula
CREATE NONCLUSTERED INDEX [IX_Customers_LastName] ON [Customers] ([LastName] ASC);
CREATE NONCLUSTERED INDEX [IX_Customers_DocumentNumber] ON [Customers] ([DocumentNumber] ASC);

-- Índice para buscar productos rápido por nombre
CREATE NONCLUSTERED INDEX [IX_Products_Name] ON [Products] ([Name] ASC);
GO

-- ==============================================================
-- 8. "QUEMADO" DE DATOS INICIALES (Data Seeding)
-- ==============================================================

-- 8.1. Quemado de Catálogos
INSERT INTO [PaymentMethods] ([PaymentMethodId], [Name]) VALUES 
(1, 'Efectivo'), (2, 'Tarjeta de Crédito/Débito'), (3, 'Transferencia');

INSERT INTO [SaleStatuses] ([StatusId], [Name]) VALUES 
(0, 'Anulada'), (1, 'Completada');
GO

-- 8.2. Quemado de Productos
INSERT INTO [Products] ([Name], [Price], [Stock]) VALUES 
('Laptop Lenovo ThinkPad', 850.50, 15),
('Mouse Inalámbrico Logitech', 25.00, 50),
('Teclado Mecánico Redragon', 45.99, 30),
('Monitor Samsung 24 Pulgadas', 150.00, 20),
('Cable HDMI 2 Metros', 5.75, 100),
('Memoria RAM 8GB DDR4', 35.00, 40),
('Disco Sólido SSD 500GB', 55.00, 25);
GO

-- 8.3. Quemado de Clientes
INSERT INTO [Customers] ([DocumentNumber], [FirstName], [LastName], [Phone], [Email], [Address], [City]) VALUES 
('9999999999', 'Consumidor', 'Final', '9999999999', 'cf@tienda.com', 'S/N', 'N/A'),
('1712345678', 'Juan', 'Perez', '0991234567', 'juan.perez@correo.com', 'Av. 10 de Agosto', 'Quito'),
('0912345678', 'Maria', 'Gomez', '0987654321', 'maria.g@correo.com', 'Malecón 2000', 'Guayaquil'),
('0102345678', 'Carlos', 'Andrade', '0971112233', 'candrade@empresa.ec', 'Calle Larga', 'Cuenca');
GO