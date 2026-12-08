-- ============================================================================
-- 2. POBLADO DE TABLAS DE HECHOS (FACT TABLES)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- HECHO: factManoDeObra
-- Componente SSIS: 'Poblar factManoDeObra' (Origen OLE DB)
-- Propósito: Mide los costos y horas reales invertidas por estación/departamento
--            frente al costo planificado en la ruta de manufactura.
-- ----------------------------------------------------------------------------
SELECT
    CAST(CONVERT(CHAR(8), wor.ActualStartDate, 112) AS INT) AS FechaID,
    wor.LocationID AS DepartamentoID,
    ISNULL(s.ShiftID, 0) AS TurnoID,
    wor.WorkOrderID AS NumeroOrden,
    wor.OperationSequence AS SecuenciaOperacion,
    CAST(wor.ActualResourceHrs AS DECIMAL(9,2)) AS HorasReales,
    CAST(wor.ActualCost AS MONEY) AS CostoReal,
    CAST(wor.PlannedCost AS MONEY) AS CostoPlanificado,
    CAST((wor.ActualCost - wor.PlannedCost) AS MONEY) AS DesviacionCosto
FROM AdventureWorks2025.Production.WorkOrderRouting wor
LEFT JOIN AdventureWorks2025.HumanResources.Shift s
    ON CAST(wor.ActualStartDate AS TIME) BETWEEN s.StartTime AND s.EndTime
WHERE wor.ActualStartDate IS NOT NULL;


-- ----------------------------------------------------------------------------
-- HECHO: factMermaProduccion
-- Componente SSIS: 'Poblar factMermaProduccion' (Origen OLE DB)
-- Propósito: Registra las unidades descartadas (scrap) por orden de producción
--            y calcula el impacto financiero valorado al costo estándar.
-- ----------------------------------------------------------------------------
SELECT
    CAST(CONVERT(CHAR(8), wo.StartDate, 112) AS INT) AS FechaID,
    wo.ProductID,
    ISNULL(wor.LocationID, 0) AS DepartamentoID,
    ISNULL(s.ShiftID, 0) AS TurnoID,
    0 AS SupervisorID,
    wo.WorkOrderID AS NumeroOrden,
    wo.OrderQty AS CantidadOrdenada,
    wo.ScrappedQty AS CantidadDesechada,
    CAST((wo.ScrappedQty * p.StandardCost) AS MONEY) AS ImpactoFinanciero
FROM AdventureWorks2025.Production.WorkOrder wo
JOIN AdventureWorks2025.Production.Product p
    ON wo.ProductID = p.ProductID
LEFT JOIN AdventureWorks2025.Production.WorkOrderRouting wor
    ON wo.WorkOrderID = wor.WorkOrderID AND wor.OperationSequence = 1
LEFT JOIN AdventureWorks2025.HumanResources.Shift s
    ON CAST(wor.ActualStartDate AS TIME) BETWEEN s.StartTime AND s.EndTime;


-- ----------------------------------------------------------------------------
-- HECHO: factProductividadVentas
-- Componente SSIS: 'Poblar factProductividadVentas' (Origen OLE DB)
-- Propósito: Analiza la rentabilidad del canal comercial comparando el monto vendido
--            contra el costo salarial y comisiones (manejando ventas web con EmpleadoID = 0).
-- ----------------------------------------------------------------------------
SELECT
    CAST(CONVERT(CHAR(8), soh.OrderDate, 112) AS INT) AS FechaID,
    ISNULL(soh.SalesPersonID, 0) AS EmpleadoID,
    ISNULL(soh.TerritoryID, 0) AS TerritorioID,
    soh.SalesOrderID AS NumeroVenta,
    CAST(ISNULL(soh.SubTotal, 0) AS MONEY) AS MontoVenta,
    CAST(ISNULL(((eph.Rate * 160) + ISNULL(sp.Bonus, 0) + (soh.SubTotal * ISNULL(sp.CommissionPct, 0))), 0) AS MONEY) AS CostoSalarial,
    CAST(ISNULL((soh.SubTotal * ISNULL(sp.CommissionPct, 0)), 0) AS MONEY) AS Comision
FROM AdventureWorks2025.Sales.SalesOrderHeader soh
LEFT JOIN AdventureWorks2025.Sales.SalesPerson sp
    ON soh.SalesPersonID = sp.BusinessEntityID
LEFT JOIN (
    SELECT BusinessEntityID, Rate,
           ROW_NUMBER() OVER (PARTITION BY BusinessEntityID ORDER BY RateChangeDate DESC) AS rn
    FROM AdventureWorks2025.HumanResources.EmployeePayHistory
) eph ON sp.BusinessEntityID = eph.BusinessEntityID AND eph.rn = 1;


-- ----------------------------------------------------------------------------
-- HECHO: factRetrasosProduccion
-- Componente SSIS: 'Poblar factRetrasosProduccion' (Origen OLE DB)
-- Propósito: Cuantifica los días de demora de cada orden respecto a su fecha límite (DueDate)
--            y marca mediante bandera booleana si la orden se entregó retrasada.
-- ----------------------------------------------------------------------------
SELECT
    CAST(CONVERT(CHAR(8), wo.EndDate, 112) AS INT) AS FechaID,
    wo.ProductID,
    ISNULL(wor.LocationID, 0) AS DepartamentoID,
    0 AS SupervisorID,
    wo.WorkOrderID AS NumeroOrden,
    CASE WHEN wo.EndDate > wo.DueDate THEN DATEDIFF(DAY, wo.DueDate, wo.EndDate) ELSE 0 END AS DiasRetraso,
    CAST(CASE WHEN wo.EndDate > wo.DueDate THEN 1 ELSE 0 END AS TINYINT) AS OrdenRetrasada,
    CAST(0 AS DECIMAL(7,2)) AS DiasAusencia
FROM AdventureWorks2025.Production.WorkOrder wo
LEFT JOIN AdventureWorks2025.Production.WorkOrderRouting wor
    ON wo.WorkOrderID = wor.WorkOrderID AND wor.OperationSequence = 1
WHERE wo.EndDate IS NOT NULL;


-- ----------------------------------------------------------------------------
-- HECHO: factComprasProveedores
-- Componente SSIS: 'Poblar factComprasProveedores' (Origen OLE DB)
-- Propósito: Evalúa el desempeño del aprovisionamiento, calculando la variación
--            del costo unitario frente al estándar y el margen de contribución.
-- ----------------------------------------------------------------------------
SELECT
    CAST(CONVERT(CHAR(8), poh.OrderDate, 112) AS INT) AS FechaID,
    pod.ProductID,
    poh.VendorID AS ProveedorID,
    pod.PurchaseOrderID AS NumeroOrdenCompra,
    pod.PurchaseOrderDetailID AS NumeroDetalleCompra,
    pod.OrderQty AS CantidadComprada,
    CAST(pod.LineTotal AS MONEY) AS MontoCompra,
    CAST((p.StandardCost * pod.OrderQty) AS MONEY) AS CostoEstandar,
    CAST(((pod.UnitPrice - p.StandardCost) * pod.OrderQty) AS MONEY) AS VariacionCosto,
    CAST(((p.StandardCost * pod.OrderQty) - pod.LineTotal) AS MONEY) AS MargenContribucion
FROM AdventureWorks2025.Purchasing.PurchaseOrderDetail pod
JOIN AdventureWorks2025.Purchasing.PurchaseOrderHeader poh
    ON pod.PurchaseOrderID = poh.PurchaseOrderID
JOIN AdventureWorks2025.Production.Product p
    ON pod.ProductID = p.ProductID;
