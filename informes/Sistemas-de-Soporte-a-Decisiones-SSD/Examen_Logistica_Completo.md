# Examen DSS – Variante 2: Optimización de Inventarios y Logística de Envíos

Base de origen: `AdventureWorks2025` · Instancia: `CRISTIANDDGA\TABULAR` · Base nueva: `DW_Logistica`

## 0. Lo primero que debes saber de los datos (verificado en tu instancia)

| Hallazgo | Dato |
|---|---|
| Pedidos de venta con envío posterior al vencimiento | **0** de 31.465 (el envío sale siempre 5 días antes de `DueDate`) |
| Retraso real | Está en **compras**: 2 órdenes de compra, **379 días**, todas con `OVERSEAS - DELUXE` y proveedores de **California** |
| Transportistas usados en ventas | Solo 2: `XRQ - TRUCK GROUND` (online) y `CARGO TRANSPORT 5` (B2B) |
| SLA y penalidad | **No existen en el origen.** Son supuestos editables guardados en `DimTransportista` (SLA en días, 2 % del flete por día) |
| Inventario | 1.069 filas, 432 productos, 14 ubicaciones, 335.974 unidades |

**Frase para defender en el examen:** "Con `DueDate` vs `ShipDate` las ventas no tienen retraso, así que medí el cumplimiento de SLA con el *lead time* pedido→envío y el retraso real con las órdenes de compra".

## 1. Modelo en estrella

3 hechos (granularidad distinta) y 6 dimensiones conformadas, sin copo de nieve:

| Tabla | Grano |
|---|---|
| `FactEnvios` | línea de pedido de venta (121.317) |
| `FactCompras` | línea de orden de compra (8.845) |
| `FactInventario` | producto × ubicación (1.069) |
| `DimFecha`, `DimTransportista`, `DimGeografia`, `DimProducto`, `DimProveedor`, `DimUbicacion` | una fila por miembro (+ miembro `-1` desconocido) |

## 2. Script SQL completo (crear base, tablas y poblarlas)

Ejecuta en SSMS de arriba abajo. Es re-ejecutable (borra y recrea `DW_Logistica`). Al final, la tabla `AuditoriaCarga` debe mostrar todo en `OK`.

```sql
/* ============================================================================
   DW_LOGISTICA  -  Centro de control de logistica e inventarios
   Origen : AdventureWorks2025      Destino: DW_Logistica (misma instancia)
   Instancia: CRISTIANDDGA\TABULAR
   Ejecutar de arriba hacia abajo en SSMS. Es re-ejecutable (recrea la BD).
   ============================================================================ */

/* ---------------------------------------------------------------------------
   PASO 1. CREAR LA BASE DE DATOS
   --------------------------------------------------------------------------- */
USE master;
GO
IF DB_ID(N'DW_Logistica') IS NOT NULL
BEGIN
    ALTER DATABASE DW_Logistica SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE DW_Logistica;
END;
GO
CREATE DATABASE DW_Logistica;
GO
USE DW_Logistica;
GO

/* ---------------------------------------------------------------------------
   PASO 2. DDL - DIMENSIONES (estrella, sin copo de nieve)
   --------------------------------------------------------------------------- */
CREATE TABLE dbo.DimFecha (
    FechaKey      INT          NOT NULL CONSTRAINT PK_DimFecha PRIMARY KEY,  -- AAAAMMDD
    Fecha         DATE         NOT NULL CONSTRAINT UQ_DimFecha_Fecha UNIQUE,
    Anio          SMALLINT     NOT NULL,
    Trimestre     TINYINT      NOT NULL,
    MesNum        TINYINT      NOT NULL,
    Mes           NVARCHAR(12) NOT NULL,
    AnioMes       CHAR(7)      NOT NULL,      -- 2024-03 (ordena bien como texto)
    DiaSemanaNum  TINYINT      NOT NULL,      -- 1 = lunes
    DiaSemana     NVARCHAR(12) NOT NULL,
    EsFinDeSemana BIT          NOT NULL
);

CREATE TABLE dbo.DimTransportista (
    TransportistaKey INT          NOT NULL CONSTRAINT PK_DimTransportista PRIMARY KEY,
    Transportista    NVARCHAR(50) NOT NULL,
    CostoBase        DECIMAL(9,2) NOT NULL,
    TarifaPorLibra   DECIMAL(9,2) NOT NULL,
    SLADias          TINYINT      NOT NULL,      -- dias maximos pedido->envio (SUPUESTO contractual)
    PenalidadPctDia  DECIMAL(5,4) NOT NULL       -- % del flete por dia de incumplimiento (SUPUESTO)
);

CREATE TABLE dbo.DimGeografia (                  -- ruta = pais / provincia de destino (ventas) u origen (compras)
    GeografiaKey    INT          NOT NULL CONSTRAINT PK_DimGeografia PRIMARY KEY,
    Provincia       NVARCHAR(50) NOT NULL,
    CodigoPais      NVARCHAR(3)  NOT NULL,
    Pais            NVARCHAR(50) NOT NULL,
    RegionVentas    NVARCHAR(50) NOT NULL,
    TerritorioVenta NVARCHAR(50) NOT NULL
);

CREATE TABLE dbo.DimProducto (
    ProductoKey     INT           NOT NULL CONSTRAINT PK_DimProducto PRIMARY KEY,
    Producto        NVARCHAR(100) NOT NULL,
    NumeroProducto  NVARCHAR(25)  NOT NULL,
    Color           NVARCHAR(15)  NOT NULL,
    Subcategoria    NVARCHAR(50)  NOT NULL,
    Categoria       NVARCHAR(50)  NOT NULL,
    CostoEstandar   DECIMAL(19,4) NOT NULL,
    StockSeguridad  SMALLINT      NOT NULL,
    PuntoReorden    SMALLINT      NOT NULL
);

CREATE TABLE dbo.DimProveedor (
    ProveedorKey INT           NOT NULL CONSTRAINT PK_DimProveedor PRIMARY KEY,
    Proveedor    NVARCHAR(100) NOT NULL,
    Calificacion TINYINT       NOT NULL,         -- 1 (mejor) a 5
    Preferido    BIT           NOT NULL,
    Activo       BIT           NOT NULL
);

CREATE TABLE dbo.DimUbicacion (
    UbicacionKey INT          NOT NULL CONSTRAINT PK_DimUbicacion PRIMARY KEY,
    Ubicacion    NVARCHAR(50) NOT NULL
);
GO

/* ---------------------------------------------------------------------------
   PASO 3. DDL - HECHOS
   FactEnvios     : una fila por linea de pedido de venta   (salida)
   FactCompras    : una fila por linea de orden de compra   (entrada)
   FactInventario : foto actual producto x ubicacion
   --------------------------------------------------------------------------- */
CREATE TABLE dbo.FactEnvios (
    NumeroPedido           INT           NOT NULL,
    LineaPedido            INT           NOT NULL,
    FechaPedidoKey         INT           NOT NULL,
    FechaVencimientoKey    INT           NOT NULL,
    FechaEnvioKey          INT           NOT NULL,
    TransportistaKey       INT           NOT NULL,
    GeografiaKey           INT           NOT NULL,
    ProductoKey            INT           NOT NULL,
    Cantidad               INT           NOT NULL,
    ImporteLinea           DECIMAL(19,4) NOT NULL,
    FleteAsignado          DECIMAL(19,6) NOT NULL,   -- Freight prorrateado por peso de la linea
    DiasLeadTime           INT           NOT NULL,   -- pedido -> envio
    DiasHolguraVencimiento INT           NOT NULL,   -- envio - vencimiento (negativo = adelantado)
    DiasRetraso            INT           NOT NULL,   -- solo si el envio supera el vencimiento
    CONSTRAINT PK_FactEnvios PRIMARY KEY (NumeroPedido, LineaPedido),
    CONSTRAINT FK_Env_FPed FOREIGN KEY (FechaPedidoKey)      REFERENCES dbo.DimFecha(FechaKey),
    CONSTRAINT FK_Env_FVen FOREIGN KEY (FechaVencimientoKey) REFERENCES dbo.DimFecha(FechaKey),
    CONSTRAINT FK_Env_FEnv FOREIGN KEY (FechaEnvioKey)       REFERENCES dbo.DimFecha(FechaKey),
    CONSTRAINT FK_Env_Tra  FOREIGN KEY (TransportistaKey)    REFERENCES dbo.DimTransportista(TransportistaKey),
    CONSTRAINT FK_Env_Geo  FOREIGN KEY (GeografiaKey)        REFERENCES dbo.DimGeografia(GeografiaKey),
    CONSTRAINT FK_Env_Pro  FOREIGN KEY (ProductoKey)         REFERENCES dbo.DimProducto(ProductoKey)
);

CREATE TABLE dbo.FactCompras (
    NumeroOrdenCompra      INT           NOT NULL,
    LineaOrdenCompra       INT           NOT NULL,
    FechaPedidoKey         INT           NOT NULL,
    FechaVencimientoKey    INT           NOT NULL,
    FechaEnvioKey          INT           NOT NULL,
    TransportistaKey       INT           NOT NULL,
    ProveedorKey           INT           NOT NULL,
    ProductoKey            INT           NOT NULL,
    GeografiaKey           INT           NOT NULL,   -- origen: direccion del proveedor
    CantidadOrdenada       INT           NOT NULL,
    CantidadRecibida       DECIMAL(9,2)  NOT NULL,
    CantidadRechazada      DECIMAL(9,2)  NOT NULL,
    ImporteLinea           DECIMAL(19,4) NOT NULL,
    FleteAsignado          DECIMAL(19,6) NOT NULL,
    DiasLeadTime           INT           NOT NULL,
    DiasHolguraVencimiento INT           NOT NULL,
    DiasRetraso            INT           NOT NULL,
    CONSTRAINT PK_FactCompras PRIMARY KEY (NumeroOrdenCompra, LineaOrdenCompra),
    CONSTRAINT FK_Com_FPed FOREIGN KEY (FechaPedidoKey)      REFERENCES dbo.DimFecha(FechaKey),
    CONSTRAINT FK_Com_FVen FOREIGN KEY (FechaVencimientoKey) REFERENCES dbo.DimFecha(FechaKey),
    CONSTRAINT FK_Com_FEnv FOREIGN KEY (FechaEnvioKey)       REFERENCES dbo.DimFecha(FechaKey),
    CONSTRAINT FK_Com_Tra  FOREIGN KEY (TransportistaKey)    REFERENCES dbo.DimTransportista(TransportistaKey),
    CONSTRAINT FK_Com_Prv  FOREIGN KEY (ProveedorKey)        REFERENCES dbo.DimProveedor(ProveedorKey),
    CONSTRAINT FK_Com_Pro  FOREIGN KEY (ProductoKey)         REFERENCES dbo.DimProducto(ProductoKey),
    CONSTRAINT FK_Com_Geo  FOREIGN KEY (GeografiaKey)        REFERENCES dbo.DimGeografia(GeografiaKey)
);

CREATE TABLE dbo.FactInventario (
    ProductoKey  INT NOT NULL,
    UbicacionKey INT NOT NULL,
    Cantidad     INT NOT NULL,
    CONSTRAINT PK_FactInventario PRIMARY KEY (ProductoKey, UbicacionKey),
    CONSTRAINT FK_Inv_Pro FOREIGN KEY (ProductoKey)  REFERENCES dbo.DimProducto(ProductoKey),
    CONSTRAINT FK_Inv_Ubi FOREIGN KEY (UbicacionKey) REFERENCES dbo.DimUbicacion(UbicacionKey)
);

CREATE TABLE dbo.AuditoriaCarga (
    Regla     NVARCHAR(120) NOT NULL,
    Esperado  DECIMAL(19,4) NULL,
    Observado DECIMAL(19,4) NULL,
    Estado    AS (CASE WHEN ABS(ISNULL(Esperado,0) - ISNULL(Observado,0)) < 1 THEN 'OK' ELSE 'FALLA' END)
);
GO

-- Indices de apoyo a las consultas del modelo (predicados sobre claves enteras)
CREATE INDEX IX_FactEnvios_FechaEnvio  ON dbo.FactEnvios(FechaEnvioKey)  INCLUDE (TransportistaKey, GeografiaKey, DiasRetraso, FleteAsignado);
CREATE INDEX IX_FactEnvios_Producto    ON dbo.FactEnvios(ProductoKey)    INCLUDE (Cantidad);
CREATE INDEX IX_FactCompras_FechaEnvio ON dbo.FactCompras(FechaEnvioKey) INCLUDE (TransportistaKey, ProveedorKey, DiasRetraso);
CREATE INDEX IX_FactCompras_Producto   ON dbo.FactCompras(ProductoKey);
GO

/* ---------------------------------------------------------------------------
   PASO 4. DML - CARGA DE DIMENSIONES (en una sola transaccion)
   Miembro desconocido = -1 en cada dimension (evita NULL en las claves).
   --------------------------------------------------------------------------- */
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- DimFecha: calendario continuo que cubre todas las fechas de pedido, vencimiento y envio
DECLARE @ini DATE, @fin DATE;
SELECT @ini = DATEFROMPARTS(YEAR(MIN(d)), 1, 1),
       @fin = DATEFROMPARTS(YEAR(MAX(d)), 12, 31)
FROM (
    SELECT OrderDate d FROM AdventureWorks2025.Sales.SalesOrderHeader
    UNION ALL SELECT DueDate  FROM AdventureWorks2025.Sales.SalesOrderHeader
    UNION ALL SELECT ShipDate FROM AdventureWorks2025.Sales.SalesOrderHeader
    UNION ALL SELECT OrderDate FROM AdventureWorks2025.Purchasing.PurchaseOrderHeader
    UNION ALL SELECT ShipDate  FROM AdventureWorks2025.Purchasing.PurchaseOrderHeader
    UNION ALL SELECT DueDate   FROM AdventureWorks2025.Purchasing.PurchaseOrderDetail
) x;

;WITH N AS (
    SELECT TOP (DATEDIFF(DAY, @ini, @fin) + 1)
           DATEADD(DAY, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) - 1, @ini) AS Fecha
    FROM sys.all_objects a CROSS JOIN sys.all_objects b
)
INSERT dbo.DimFecha (FechaKey, Fecha, Anio, Trimestre, MesNum, Mes, AnioMes, DiaSemanaNum, DiaSemana, EsFinDeSemana)
SELECT CONVERT(INT, CONVERT(CHAR(8), Fecha, 112)),
       Fecha, YEAR(Fecha), DATEPART(QUARTER, Fecha), MONTH(Fecha),
       CHOOSE(MONTH(Fecha), N'Enero',N'Febrero',N'Marzo',N'Abril',N'Mayo',N'Junio',
                            N'Julio',N'Agosto',N'Septiembre',N'Octubre',N'Noviembre',N'Diciembre'),
       CONVERT(CHAR(7), Fecha, 120),
       DATEDIFF(DAY, '19000101', Fecha) % 7 + 1,                      -- 1900-01-01 fue lunes
       CHOOSE(DATEDIFF(DAY, '19000101', Fecha) % 7 + 1,
              N'Lunes',N'Martes',N'Miércoles',N'Jueves',N'Viernes',N'Sábado',N'Domingo'),
       CASE WHEN DATEDIFF(DAY, '19000101', Fecha) % 7 >= 5 THEN 1 ELSE 0 END
FROM N;

-- DimTransportista (ShipMethod). SLA y penalidad son SUPUESTOS editables, no vienen del origen.
INSERT dbo.DimTransportista VALUES (-1, N'Transportista desconocido', 0, 0, 7, 0.02);
INSERT dbo.DimTransportista (TransportistaKey, Transportista, CostoBase, TarifaPorLibra, SLADias, PenalidadPctDia)
SELECT ShipMethodID, Name, ShipBase, ShipRate,
       CASE ShipMethodID WHEN 1 THEN 8      -- TRUCK GROUND: 8 dias
                         WHEN 2 THEN 5      -- EXPRESS
                         WHEN 3 THEN 14     -- OVERSEAS
                         WHEN 4 THEN 3      -- OVERNIGHT
                         WHEN 5 THEN 7      -- CARGO TRANSPORT 5
                         ELSE 7 END,
       0.0200                               -- 2 % del flete por dia de retraso
FROM AdventureWorks2025.Purchasing.ShipMethod;

-- DimGeografia (provincia -> pais -> region de ventas)
INSERT dbo.DimGeografia VALUES (-1, N'Sin provincia', N'--', N'Sin pais', N'Sin region', N'Sin territorio');
INSERT dbo.DimGeografia (GeografiaKey, Provincia, CodigoPais, Pais, RegionVentas, TerritorioVenta)
SELECT sp.StateProvinceID, sp.Name, sp.CountryRegionCode, cr.Name,
       ISNULL(st.[Group], N'Sin region'), ISNULL(st.Name, N'Sin territorio')
FROM AdventureWorks2025.Person.StateProvince sp
JOIN AdventureWorks2025.Person.CountryRegion cr ON cr.CountryRegionCode = sp.CountryRegionCode
LEFT JOIN AdventureWorks2025.Sales.SalesTerritory st ON st.TerritoryID = sp.TerritoryID;

-- DimProducto (categoria y subcategoria aplanadas; NULL -> 'Sin ...')
INSERT dbo.DimProducto VALUES (-1, N'Producto desconocido', N'N/A', N'Sin color', N'Sin subcategoría', N'Sin categoría', 0, 0, 0);
INSERT dbo.DimProducto (ProductoKey, Producto, NumeroProducto, Color, Subcategoria, Categoria, CostoEstandar, StockSeguridad, PuntoReorden)
SELECT p.ProductID, p.Name, p.ProductNumber, ISNULL(p.Color, N'Sin color'),
       ISNULL(sc.Name, N'Sin subcategoría'), ISNULL(c.Name, N'Sin categoría'),
       p.StandardCost, p.SafetyStockLevel, p.ReorderPoint
FROM AdventureWorks2025.Production.Product p
LEFT JOIN AdventureWorks2025.Production.ProductSubcategory sc ON sc.ProductSubcategoryID = p.ProductSubcategoryID
LEFT JOIN AdventureWorks2025.Production.ProductCategory c      ON c.ProductCategoryID     = sc.ProductCategoryID;

-- DimProveedor
INSERT dbo.DimProveedor VALUES (-1, N'Proveedor desconocido', 5, 0, 0);
INSERT dbo.DimProveedor (ProveedorKey, Proveedor, Calificacion, Preferido, Activo)
SELECT BusinessEntityID, Name, CreditRating, PreferredVendorStatus, ActiveFlag
FROM AdventureWorks2025.Purchasing.Vendor;

-- DimUbicacion (bodegas / centros de trabajo)
INSERT dbo.DimUbicacion VALUES (-1, N'Sin ubicación');
INSERT dbo.DimUbicacion (UbicacionKey, Ubicacion)
SELECT LocationID, Name FROM AdventureWorks2025.Production.Location;

/* ---------------------------------------------------------------------------
   PASO 5. DML - CARGA DE HECHOS
   --------------------------------------------------------------------------- */
-- FactEnvios: JOIN cabecera-detalle (1:N, una fila por linea => sin duplicar).
-- Flete prorrateado = Freight * LineTotal / SubTotal; NULLIF protege la division por cero.
INSERT dbo.FactEnvios
    (NumeroPedido, LineaPedido, FechaPedidoKey, FechaVencimientoKey, FechaEnvioKey, TransportistaKey,
     GeografiaKey, ProductoKey, Cantidad, ImporteLinea, FleteAsignado,
     DiasLeadTime, DiasHolguraVencimiento, DiasRetraso)
SELECT d.SalesOrderID, d.SalesOrderDetailID,
       CONVERT(INT, CONVERT(CHAR(8), h.OrderDate, 112)),
       CONVERT(INT, CONVERT(CHAR(8), h.DueDate,   112)),
       CONVERT(INT, CONVERT(CHAR(8), h.ShipDate,  112)),
       ISNULL(h.ShipMethodID, -1),
       ISNULL(a.StateProvinceID, -1),
       ISNULL(d.ProductID, -1),
       d.OrderQty,
       d.LineTotal,
       ISNULL(h.Freight * d.LineTotal / NULLIF(h.SubTotal, 0), 0),
       DATEDIFF(DAY, h.OrderDate, h.ShipDate),
       DATEDIFF(DAY, h.DueDate,   h.ShipDate),
       CASE WHEN h.ShipDate > h.DueDate THEN DATEDIFF(DAY, h.DueDate, h.ShipDate) ELSE 0 END
FROM AdventureWorks2025.Sales.SalesOrderDetail d
JOIN AdventureWorks2025.Sales.SalesOrderHeader h ON h.SalesOrderID = d.SalesOrderID
LEFT JOIN AdventureWorks2025.Person.Address a    ON a.AddressID    = h.ShipToAddressID
WHERE h.ShipDate IS NOT NULL;

-- FactCompras: el vencimiento esta en el DETALLE, el envio y el flete en la CABECERA.
-- OUTER APPLY TOP 1 garantiza una sola direccion por proveedor (sin duplicar lineas).
INSERT dbo.FactCompras
    (NumeroOrdenCompra, LineaOrdenCompra, FechaPedidoKey, FechaVencimientoKey, FechaEnvioKey, TransportistaKey,
     ProveedorKey, ProductoKey, GeografiaKey, CantidadOrdenada, CantidadRecibida, CantidadRechazada,
     ImporteLinea, FleteAsignado, DiasLeadTime, DiasHolguraVencimiento, DiasRetraso)
SELECT d.PurchaseOrderID, d.PurchaseOrderDetailID,
       CONVERT(INT, CONVERT(CHAR(8), h.OrderDate, 112)),
       CONVERT(INT, CONVERT(CHAR(8), d.DueDate,   112)),
       CONVERT(INT, CONVERT(CHAR(8), h.ShipDate,  112)),
       ISNULL(h.ShipMethodID, -1),
       ISNULL(h.VendorID, -1),
       ISNULL(d.ProductID, -1),
       ISNULL(dir.StateProvinceID, -1),
       d.OrderQty, d.ReceivedQty, d.RejectedQty,
       d.LineTotal,
       ISNULL(h.Freight * d.LineTotal / NULLIF(h.SubTotal, 0), 0),
       DATEDIFF(DAY, h.OrderDate, h.ShipDate),
       DATEDIFF(DAY, d.DueDate,   h.ShipDate),
       CASE WHEN h.ShipDate > d.DueDate THEN DATEDIFF(DAY, d.DueDate, h.ShipDate) ELSE 0 END
FROM AdventureWorks2025.Purchasing.PurchaseOrderDetail d
JOIN AdventureWorks2025.Purchasing.PurchaseOrderHeader h ON h.PurchaseOrderID = d.PurchaseOrderID
OUTER APPLY (
    SELECT TOP (1) a.StateProvinceID
    FROM AdventureWorks2025.Person.BusinessEntityAddress bea
    JOIN AdventureWorks2025.Person.Address a ON a.AddressID = bea.AddressID
    WHERE bea.BusinessEntityID = h.VendorID
    ORDER BY bea.AddressID
) dir
WHERE h.ShipDate IS NOT NULL;

-- FactInventario: existencias fisicas por producto y ubicacion
INSERT dbo.FactInventario (ProductoKey, UbicacionKey, Cantidad)
SELECT ProductID, LocationID, Quantity
FROM AdventureWorks2025.Production.ProductInventory;

COMMIT TRANSACTION;
GO

/* ---------------------------------------------------------------------------
   PASO 6. AUDITORIA DE CALIDAD (conciliacion contra el origen)
   --------------------------------------------------------------------------- */
INSERT dbo.AuditoriaCarga (Regla, Esperado, Observado)
SELECT N'FactEnvios = lineas de pedido origen', (SELECT COUNT(*) FROM AdventureWorks2025.Sales.SalesOrderDetail), (SELECT COUNT(*) FROM dbo.FactEnvios)
UNION ALL SELECT N'Importe FactEnvios = suma LineTotal', (SELECT SUM(LineTotal) FROM AdventureWorks2025.Sales.SalesOrderDetail), (SELECT SUM(ImporteLinea) FROM dbo.FactEnvios)
UNION ALL SELECT N'Flete FactEnvios = suma Freight', (SELECT SUM(Freight) FROM AdventureWorks2025.Sales.SalesOrderHeader), (SELECT SUM(FleteAsignado) FROM dbo.FactEnvios)
UNION ALL SELECT N'Pedidos distintos = cabeceras origen', (SELECT COUNT(*) FROM AdventureWorks2025.Sales.SalesOrderHeader), (SELECT COUNT(DISTINCT NumeroPedido) FROM dbo.FactEnvios)
UNION ALL SELECT N'FactCompras = lineas de compra origen', (SELECT COUNT(*) FROM AdventureWorks2025.Purchasing.PurchaseOrderDetail), (SELECT COUNT(*) FROM dbo.FactCompras)
UNION ALL SELECT N'Flete FactCompras = suma Freight', (SELECT SUM(Freight) FROM AdventureWorks2025.Purchasing.PurchaseOrderHeader), (SELECT SUM(FleteAsignado) FROM dbo.FactCompras)
UNION ALL SELECT N'FactInventario = filas origen', (SELECT COUNT(*) FROM AdventureWorks2025.Production.ProductInventory), (SELECT COUNT(*) FROM dbo.FactInventario)
UNION ALL SELECT N'Existencias totales', (SELECT SUM(Quantity) FROM AdventureWorks2025.Production.ProductInventory), (SELECT SUM(Cantidad) FROM dbo.FactInventario)
UNION ALL SELECT N'Lineas duplicadas en FactEnvios', 0, (SELECT COUNT(*) FROM (SELECT NumeroPedido, LineaPedido FROM dbo.FactEnvios GROUP BY NumeroPedido, LineaPedido HAVING COUNT(*) > 1) q)
UNION ALL SELECT N'Miembros desconocidos usados en FactCompras', 0, (SELECT COUNT(*) FROM dbo.FactCompras WHERE GeografiaKey = -1 OR ProveedorKey = -1);

SELECT * FROM dbo.AuditoriaCarga;   -- todas deben decir OK
GO

/* ---------------------------------------------------------------------------
   PASO 7. CONSULTAS DE EXTRACCION (rubrica SQL: JOIN, GROUP BY, HAVING, fechas)
   --------------------------------------------------------------------------- */

-- 7.1 Retraso real por transportista y ruta (solo grupos con retraso)
SELECT t.Transportista, g.Pais, g.Provincia,
       COUNT(DISTINCT CASE WHEN c.DiasRetraso > 0 THEN c.NumeroOrdenCompra END) AS OrdenesRetrasadas,
       SUM(c.DiasRetraso)                            AS DiasRetrasoAcum,
       SUM(c.FleteAsignado)                          AS FleteExpuesto
FROM dbo.FactCompras c
JOIN dbo.DimTransportista t ON t.TransportistaKey = c.TransportistaKey
JOIN dbo.DimGeografia g     ON g.GeografiaKey     = c.GeografiaKey
JOIN dbo.DimFecha f         ON f.FechaKey         = c.FechaEnvioKey
WHERE f.Fecha >= '2023-01-01' AND f.Fecha < '2026-01-01'      -- rango semiabierto
GROUP BY t.Transportista, g.Pais, g.Provincia
HAVING SUM(c.DiasRetraso) > 0
ORDER BY DiasRetrasoAcum DESC;

-- 7.2 Cumplimiento del SLA de envio (ventas): lead time vs SLA del transportista
SELECT t.Transportista, t.SLADias,
       COUNT(DISTINCT e.NumeroPedido)                                              AS Pedidos,
       AVG(CAST(e.DiasLeadTime AS DECIMAL(9,2)))                                   AS LeadTimePromedio,
       COUNT(DISTINCT CASE WHEN e.DiasLeadTime > t.SLADias THEN e.NumeroPedido END) AS PedidosFueraSLA,
       SUM(CASE WHEN e.DiasLeadTime > t.SLADias
                THEN (e.DiasLeadTime - t.SLADias) * t.PenalidadPctDia * e.FleteAsignado ELSE 0 END) AS Penalizacion
FROM dbo.FactEnvios e
JOIN dbo.DimTransportista t ON t.TransportistaKey = e.TransportistaKey
GROUP BY t.Transportista, t.SLADias;

-- 7.3 Inventario vs demanda: productos con stock bajo el punto de reorden que se estan vendiendo
SELECT p.Producto, p.Categoria, p.PuntoReorden,
       i.Stock, v.UnidadesVendidas
FROM dbo.DimProducto p
JOIN (SELECT ProductoKey, SUM(Cantidad) AS Stock FROM dbo.FactInventario GROUP BY ProductoKey) i ON i.ProductoKey = p.ProductoKey
LEFT JOIN (SELECT ProductoKey, SUM(Cantidad) AS UnidadesVendidas FROM dbo.FactEnvios GROUP BY ProductoKey) v ON v.ProductoKey = p.ProductoKey
WHERE i.Stock < p.PuntoReorden
ORDER BY v.UnidadesVendidas DESC;
GO
```

## 3. Modelo en Power BI Desktop

**Obtener datos:** SQL Server → Servidor `CRISTIANDDGA\TABULAR` (no `localhost`) → Base `DW_Logistica` → Importar → seleccionar las 9 tablas (no `AuditoriaCarga`). Si pide cifrado, marca "confiar en el certificado".

**Relaciones (todas 1:N, filtro en una sola dirección, de dimensión a hecho):**

| Dimensión (lado 1) | Hecho (lado N) | Columna | Estado |
|---|---|---|---|
| `DimFecha[FechaKey]` | `FactEnvios` / `FactCompras` | `FechaEnvioKey` | **Activa** |
| `DimFecha[FechaKey]` | ambos hechos | `FechaPedidoKey`, `FechaVencimientoKey` | Inactivas (se usan con `USERELATIONSHIP`) |
| `DimTransportista[TransportistaKey]` | `FactEnvios`, `FactCompras` | `TransportistaKey` | Activa |
| `DimGeografia[GeografiaKey]` | `FactEnvios`, `FactCompras` | `GeografiaKey` | Activa |
| `DimProducto[ProductoKey]` | `FactEnvios`, `FactCompras`, `FactInventario` | `ProductoKey` | Activa |
| `DimProveedor[ProveedorKey]` | `FactCompras` | `ProveedorKey` | Activa |
| `DimUbicacion[UbicacionKey]` | `FactInventario` | `UbicacionKey` | Activa |

**Ajustes obligatorios (rúbrica "ocultar campos de unión" y "sin dependencias circulares"):**
1. Oculta todas las columnas `...Key` en los hechos y en las dimensiones.
2. `DimFecha`: *Marcar como tabla de fechas* usando `Fecha`. Ordena `Mes` por `MesNum` y `DiaSemana` por `DiaSemanaNum`.
3. Sin relaciones entre dimensiones ni entre hechos; el inventario se cruza con ventas solo a través de `DimProducto`.
4. Crea una tabla vacía `_Medidas` (Entrada de datos) y guarda ahí todas las medidas.

## 4. Medidas DAX

```dax
-- ===================== ENVÍOS (VENTAS) =====================
Pedidos = DISTINCTCOUNT ( FactEnvios[NumeroPedido] )

Unidades vendidas = SUM ( FactEnvios[Cantidad] )

Flete total = SUM ( FactEnvios[FleteAsignado] )

-- Transición de contexto: por cada pedido, CALCULATE convierte la fila en filtro
Lead time promedio (días) =
AVERAGEX (
    VALUES ( FactEnvios[NumeroPedido] ),
    CALCULATE ( MAX ( FactEnvios[DiasLeadTime] ) )
)

Pedidos fuera de SLA =
SUMX (
    VALUES ( FactEnvios[NumeroPedido] ),
    VAR _lead = CALCULATE ( MAX ( FactEnvios[DiasLeadTime] ) )
    VAR _sla  = CALCULATE ( MAX ( DimTransportista[SLADias] ) )
    RETURN IF ( _lead > _sla, 1, 0 )
)

% Cumplimiento SLA =
VAR _total = [Pedidos]
RETURN DIVIDE ( _total - [Pedidos fuera de SLA], _total )

-- Función iterativa por fila (X-function) con RELATED
Penalización SLA envíos =
SUMX (
    FactEnvios,
    VAR _sla    = RELATED ( DimTransportista[SLADias] )
    VAR _pct    = RELATED ( DimTransportista[PenalidadPctDia] )
    VAR _exceso = MAX ( 0, FactEnvios[DiasLeadTime] - _sla )
    RETURN _exceso * _pct * FactEnvios[FleteAsignado]
)

-- ===================== COMPRAS (LOGÍSTICA DE ENTRADA) =====================
Órdenes de compra = DISTINCTCOUNT ( FactCompras[NumeroOrdenCompra] )

Días de retraso = SUM ( FactCompras[DiasRetraso] )

OC retrasadas (fallos críticos) =
CALCULATE ( DISTINCTCOUNT ( FactCompras[NumeroOrdenCompra] ), FactCompras[DiasRetraso] > 0 )

Penalización SLA compras =
SUMX (
    FactCompras,
    FactCompras[DiasRetraso]
        * RELATED ( DimTransportista[PenalidadPctDia] )
        * FactCompras[FleteAsignado]
)

Penalización total = [Penalización SLA envíos] + [Penalización SLA compras]

Flete compras = SUM ( FactCompras[FleteAsignado] )

% Flete sobre compra = DIVIDE ( [Flete compras], SUM ( FactCompras[ImporteLinea] ) )

Tasa de rechazo =
DIVIDE ( SUM ( FactCompras[CantidadRechazada] ), SUM ( FactCompras[CantidadRecibida] ) )

-- ===================== DISPERSIÓN TEMPORAL =====================
Desv. estándar lead time compras = STDEVX.P ( FactCompras, FactCompras[DiasLeadTime] )

Retraso máximo (días) = MAX ( FactCompras[DiasRetraso] )

-- ===================== INTELIGENCIA DE TIEMPO =====================
Flete total mes anterior =
CALCULATE ( [Flete total], DATEADD ( DimFecha[Fecha], -1, MONTH ) )

Var. flete vs mes anterior % =
VAR _act = [Flete total]
VAR _ant = [Flete total mes anterior]
RETURN DIVIDE ( _act - _ant, _ant )

Flete total acumulado año = TOTALYTD ( [Flete total], DimFecha[Fecha] )
```

> Las relaciones por fecha de pedido y de vencimiento quedan inactivas a propósito. Si quieres una medida por vencimiento, usa `CALCULATE ( [Pedidos], USERELATIONSHIP ( DimFecha[FechaKey], FactEnvios[FechaVencimientoKey] ) )`.

```dax
-- ===================== INVENTARIO =====================
Stock total = SUM ( FactInventario[Cantidad] )

Productos bajo punto de reorden =
COUNTROWS (
    FILTER (
        VALUES ( DimProducto[ProductoKey] ),
        VAR _stock = [Stock total]
        RETURN NOT ISBLANK ( _stock ) && _stock < MAX ( DimProducto[PuntoReorden] )
    )
)

Productos agotados con demanda =
COUNTROWS (
    FILTER (
        VALUES ( DimProducto[ProductoKey] ),
        VAR _stock = [Stock total]
        RETURN NOT ISBLANK ( _stock ) && _stock = 0 && [Unidades vendidas] > 0
    )
)

Stock vs demanda (x) = DIVIDE ( [Stock total], [Unidades vendidas] )
```

### Valores de referencia (para comprobar tus medidas, sin filtros)

| Medida | Valor esperado |
|---|---|
| Pedidos | 31.465 |
| Flete total | 3.183.430,21 |
| Lead time promedio | 7,0002 días |
| Pedidos fuera de SLA | 9 |
| Penalización SLA envíos | 6,91 |
| Órdenes de compra | 4.012 |
| OC retrasadas | 2 |
| Días de retraso | 379 |
| Penalización SLA compras | 1.859,03 |
| Tasa de rechazo | 3,12 % (72.700 / 2.327.299) |
| Stock total | 335.974 |
| Productos bajo punto de reorden | 7 |

> Estos valores salen de SQL sobre `DW_Logistica`. Las medidas DAX **no las pude ejecutar** (no hay Power BI en esta sesión), así que compáralas al construirlas.

## 5. Dashboard (una sola página): "Centro de control logístico"

Lienzo 16:9, fondo gris muy claro, tarjetas blancas, **un solo color de acento (rojo) reservado para alertas**.

| Zona | Visual | Campos |
|---|---|---|
| Superior | 3 segmentadores en fila | `DimFecha[Anio]`, `DimTransportista[Transportista]`, `DimGeografia[RegionVentas]` |
| Fila 1 (6 tarjetas) | Tarjetas | Pedidos · Flete total · % Cumplimiento SLA · Penalización total · **OC retrasadas** (rojo) · **Productos bajo punto de reorden** (rojo) |
| Fila 2 izquierda | Columnas + línea (volumetría) | Eje `DimFecha[AnioMes]`; columnas `Pedidos`; línea `Flete total` |
| Fila 2 centro | Barras horizontales | `DimTransportista[Transportista]` × `Días de retraso` (resalta `OVERSEAS - DELUXE` en rojo) |
| Fila 3 izquierda | **Matriz geográfica** | Filas `Pais > Provincia`; columnas `Transportista`; valores `Días de retraso` y `Flete total` (formato condicional rojo en retraso > 0) |
| Fila 3 derecha | Tabla | `Producto`, `Stock total`, `PuntoReorden`, `Unidades vendidas`; filtrada con `Productos bajo punto de reorden` ≥ 1 |

**Guion para responder "por qué hay demoras":**
1. Las ventas cumplen: 9 de 31.465 pedidos (0,03 %) superan el SLA de `CARGO TRANSPORT 5`.
2. El problema real está en la entrada: los 379 días de retraso están concentrados en `OVERSEAS - DELUXE`, ruta California (2 OC).
3. El inventario agrava el riesgo: 7 productos están bajo su punto de reorden y varios, como guantes M y portabicicletas, ya están en 0 con alta demanda.
4. Acción: renegociar el SLA de `OVERSEAS - DELUXE` y reabastecer los productos agotados.

## 6. Lista de verificación contra la rúbrica

- [ ] **SQL (30 %)**: JOINs cabecera-detalle, `GROUP BY` + `HAVING` (consultas 7.1 y 7.2), rango de fechas semiabierto, `NULLIF` e `ISNULL`, conteos sin duplicados en `AuditoriaCarga`.
- [ ] **Modelo (20 %)**: estrella, 1:N, filtro unidireccional, claves ocultas, sin ciclos.
- [ ] **DAX (25 %)**: `CALCULATE`, `SUMX`/`AVERAGEX`/`STDEVX.P`, `DATEADD`/`TOTALYTD`, `DIVIDE` en toda división.
- [ ] **Visualización (25 %)**: una página, 6 tarjetas, 3 visuales + matriz + tabla, un solo color de alerta.
