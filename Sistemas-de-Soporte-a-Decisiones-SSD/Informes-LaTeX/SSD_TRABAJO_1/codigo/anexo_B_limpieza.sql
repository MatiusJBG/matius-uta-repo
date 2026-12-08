USE DWHEFESTO;

-- 1. Vaciar hechos
DELETE FROM factComprasProveedores;
DELETE FROM factRetrasosProduccion;
DELETE FROM factProductividadVentas;
DELETE FROM factMermaProduccion;
DELETE FROM factManoDeObra;

-- 2. Vaciar dimensiones
DELETE FROM dimProducto;
DELETE FROM dimSubCategoria;
DELETE FROM dimCategoria;
DELETE FROM dimDepartamento;
DELETE FROM dimTurno;
DELETE FROM dimEmpleado;
DELETE FROM dimProveedor;
DELETE FROM dimTerritorio;
DELETE FROM dimFecha;

-- 3. Miembros comodín (ID = 0) para integridad referencial
INSERT INTO dimCategoria (CategoriaID, Categoria)
VALUES (0, 'N/A');

INSERT INTO dimSubCategoria (SubCategoriaID, SubCategoria, CategoriaID)
VALUES (0, 'N/A', 0);

INSERT INTO dimProducto (ProductoID, Producto, SubCategoriaID, CostoEstandar)
VALUES (0, 'Producto Desconocido', 0, 0);

INSERT INTO dimDepartamento (DepartamentoID, Departamento, CostoPorHoraEstandar)
VALUES (0, 'Sin Departamento', 0);

INSERT INTO dimTurno (TurnoID, Turno, HoraInicio, HoraFin)
VALUES (0, 'Sin Turno', '00:00:00', '00:00:00');

INSERT INTO dimEmpleado (EmpleadoID, Empleado, Cargo, HorasAusencia)
VALUES (0, 'Empleado No Asignado', 'N/A', 0);

INSERT INTO dimProveedor (ProveedorID, Proveedor)
VALUES (0, 'Proveedor Desconocido');

INSERT INTO dimTerritorio (TerritorioID, Territorio, Pais, Grupo)
VALUES (0, 'Sin Territorio', 'N/A', 'N/A');
