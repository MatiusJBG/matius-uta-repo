--Migracion de datos Adventur Work

-- ============================================================================
-- PROYECTO HEFESTO: SCRIPTS CONSOLIDADOS DE POBLACIÓN (ETL)
-- ORIGEN: AdventureWorks2025  ==>  DESTINO: DWHEFESTO
-- ============================================================================

-- ============================================================================
-- 1. POBLADO DE DIMENSIONES
-- ============================================================================

-- ----------------------------------------------------------------------------
-- DIMENSIÓN: dimCategoria
-- Componente SSIS: 'Poblar dimCategoria' (Origen OLE DB)
-- Propósito: Extrae las macrocategorías de los productos para la jerarquía de producto.
-- ----------------------------------------------------------------------------
SELECT
    ProductCategoryID AS CategoriaID,
    CASE ProductCategoryID
        WHEN 1 THEN 'Bicicletas'
        WHEN 2 THEN 'Componentes'
        WHEN 3 THEN 'Ropa'
        WHEN 4 THEN 'Accesorios'
        ELSE Name
    END AS Categoria
FROM Production.ProductCategory;


-- ----------------------------------------------------------------------------
-- DIMENSIÓN: dimSubCategoria
-- Componente SSIS: 'Poblar dimSubCategoria' (Origen OLE DB)
-- Propósito: Extrae las subcategorías vinculadas a su correspondiente CategoriaID.
-- ----------------------------------------------------------------------------
SELECT
    ProductSubcategoryID AS SubCategoriaID,
    CASE ProductSubcategoryID
        -- Categoría 1: Bicicletas
        WHEN 1  THEN 'Bicicletas de Montaña'
        WHEN 2  THEN 'Bicicletas de Ruta'
        WHEN 3  THEN 'Bicicletas de Paseo'

        -- Categoría 2: Componentes
        WHEN 4  THEN 'Manillares'
        WHEN 5  THEN 'Ejes de Pedalier'
        WHEN 6  THEN 'Frenos'
        WHEN 7  THEN 'Cadenas'
        WHEN 8  THEN 'Bielas y Platos'
        WHEN 9  THEN 'Desviadores'
        WHEN 10 THEN 'Horquillas'
        WHEN 11 THEN 'Direcciones'
        WHEN 12 THEN 'Cuadros de Montaña'
        WHEN 13 THEN 'Pedales'
        WHEN 14 THEN 'Cuadros de Ruta'
        WHEN 15 THEN 'Sillines'
        WHEN 16 THEN 'Cuadros de Paseo'
        WHEN 17 THEN 'Ruedas'

        -- Categoría 3: Ropa
        WHEN 18 THEN 'Culotes'
        WHEN 19 THEN 'Gorras'
        WHEN 20 THEN 'Guantes'
        WHEN 21 THEN 'Camisetas'
        WHEN 22 THEN 'Shorts'
        WHEN 23 THEN 'Medias'
        WHEN 24 THEN 'Mallas'
        WHEN 25 THEN 'Chalecos'

        -- Categoría 4: Accesorios
        WHEN 26 THEN 'Portabicicletas'
        WHEN 27 THEN 'Soportes de Bicicleta'
        WHEN 28 THEN 'Botellas y Portabotellas'
        WHEN 29 THEN 'Limpiadores'
        WHEN 30 THEN 'Guardabarros'
        WHEN 31 THEN 'Cascos'
        WHEN 32 THEN 'Mochilas de Hidratación'
        WHEN 33 THEN 'Luces'
        WHEN 34 THEN 'Candados'
        WHEN 35 THEN 'Alforjas'
        WHEN 36 THEN 'Bombas de Aire'
        WHEN 37 THEN 'Llantas y Tubos'

        ELSE Name
    END AS SubCategoria,
    ProductCategoryID AS CategoriaID
FROM Production.ProductSubcategory;


-- ----------------------------------------------------------------------------
-- DIMENSIÓN: dimProducto
-- Componente SSIS: 'Poblar dimProducto' (Origen OLE DB)
-- Propósito: Extrae todos los productos y piezas; utiliza COALESCE para asignar
--            SubCategoriaID = 0 ('N/A') a componentes que no tienen subcategoría.
-- ----------------------------------------------------------------------------
SELECT
    p.ProductID,
    p.Name AS Producto,
    COALESCE(p.ProductSubcategoryID, 0) AS SubCategoriaID,
    p.StandardCost AS CostoEstandar
FROM AdventureWorks2025.Production.Product p;


-- ----------------------------------------------------------------------------
-- DIMENSIÓN: dimDepartamento
-- Componente SSIS: 'Poblar dimDepartamento' (Origen OLE DB)
-- Propósito: Extrae las ubicaciones de planta/centros de trabajo con su tarifa horaria.
-- ----------------------------------------------------------------------------
SELECT
    LocationID AS DepartamentoID,
    Name AS Departamento,
    CostRate AS CostoPorHoraEstandar
FROM AdventureWorks2025.Production.Location;


-- ----------------------------------------------------------------------------
-- DIMENSIÓN: dimTurno
-- Componente SSIS: 'Poblar dimTurno' (Origen OLE DB)
-- Propósito: Extrae los turnos operacionales con sus horarios de inicio y fin.
-- ----------------------------------------------------------------------------
SELECT
    ShiftID AS TurnoID,
    Name AS Turno,
    StartTime AS HoraInicio,
    EndTime AS HoraFin
FROM AdventureWorks2025.HumanResources.Shift;


-- ----------------------------------------------------------------------------
-- DIMENSIÓN: dimEmpleado
-- Componente SSIS: 'Poblar dimEmpleado' (Origen OLE DB)
-- Propósito: Extrae el personal de la empresa, concatenando nombre completo, cargo
--            y horas de ausencia registradas.
-- ----------------------------------------------------------------------------
SELECT
    e.BusinessEntityID AS EmpleadoID,
    CONCAT(p.FirstName, ' ', ISNULL(p.MiddleName + ' ', ''), p.LastName) AS Empleado,
    e.JobTitle AS Cargo,
    CAST(ISNULL(e.SickLeaveHours, 0) AS SMALLINT) AS HorasAusencia
FROM AdventureWorks2025.HumanResources.Employee e
JOIN AdventureWorks2025.Person.Person p
    ON e.BusinessEntityID = p.BusinessEntityID;


-- ----------------------------------------------------------------------------
-- DIMENSIÓN: dimProveedor
-- Componente SSIS: 'Poblar dimProveedor' (Origen OLE DB)
-- Propósito: Extrae los proveedores registrados para el análisis de compras.
-- ----------------------------------------------------------------------------
SELECT
    BusinessEntityID AS ProveedorID,
    Name AS Proveedor
FROM AdventureWorks2025.Purchasing.Vendor;


-- ----------------------------------------------------------------------------
-- DIMENSIÓN: dimTerritorio
-- Componente SSIS: 'Poblar dimTerritorio' (Origen OLE DB)
-- Propósito: Extrae las regiones geográficas de ventas, país y grupo continental.
-- ----------------------------------------------------------------------------
SELECT
    TerritoryID,
    Name AS Territorio,
    CountryRegionCode AS Pais,
    [Group] AS Grupo
FROM AdventureWorks2025.Sales.SalesTerritory;


-- ----------------------------------------------------------------------------
-- DIMENSIÓN: dimFecha
-- Componente SSIS: 'Poblar dimFecha' (Origen OLE DB)
-- Propósito: Generación continua del calendario analítico mediante CTE recursiva
--            abarcando todo el rango de fechas de producción, ventas y compras.
-- ----------------------------------------------------------------------------
WITH RangoFechas AS (
    SELECT
        MIN(FechaMin) AS FechaInicio,
        MAX(FechaMax) AS FechaFin
    FROM (
        SELECT MIN(StartDate) AS FechaMin, MAX(EndDate) AS FechaMax FROM AdventureWorks2025.Production.WorkOrder
        UNION ALL
        SELECT MIN(OrderDate), MAX(OrderDate) FROM AdventureWorks2025.Sales.SalesOrderHeader
        UNION ALL
        SELECT MIN(OrderDate), MAX(OrderDate) FROM AdventureWorks2025.Purchasing.PurchaseOrderHeader
    ) Limites
),
GeneradorFechas AS (
    SELECT FechaInicio AS Fecha
    FROM RangoFechas
    UNION ALL
    SELECT DATEADD(DAY, 1, Fecha)
    FROM GeneradorFechas, RangoFechas
    WHERE Fecha < RangoFechas.FechaFin
)
SELECT
    CAST(CONVERT(CHAR(8), Fecha, 112) AS INT) AS FechaID,
    Fecha,
    YEAR(Fecha) AS Anio,
    CASE WHEN MONTH(Fecha) <= 6 THEN 1 ELSE 2 END AS Semestre,
    DATEPART(QUARTER, Fecha) AS Trimestre,
    MONTH(Fecha) AS Mes,
    DATENAME(MONTH, Fecha) AS NombreMes,
    DATENAME(WEEKDAY, Fecha) AS DiaDeLaSemana
FROM GeneradorFechas
OPTION (MAXRECURSION 0);
