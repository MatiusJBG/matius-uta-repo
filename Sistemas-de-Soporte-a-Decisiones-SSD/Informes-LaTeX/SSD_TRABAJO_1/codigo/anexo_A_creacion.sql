CREATE DATABASE DWHEFESTO;
USE DWHEFESTO;
GO

--CREACION DE LAS TABLAS DE DIMENSIONES

-- Dimensión Fecha
CREATE TABLE dimFecha (
    FechaID INT NOT NULL PRIMARY KEY, -- Formato AAAAMMDD
    Fecha DATE NOT NULL,
    Anio INT NOT NULL,
    Semestre INT NOT NULL,
    Trimestre INT NOT NULL,
    Mes INT NOT NULL,
    NombreMes VARCHAR(20) NOT NULL,
    DiaDeLaSemana VARCHAR(15) NOT NULL
);
GO

-- Jerarquía de Producto (Copo de Nieve)
CREATE TABLE dimCategoria (
    CategoriaID INT NOT NULL PRIMARY KEY,
    Categoria VARCHAR(50) NOT NULL
);
GO

CREATE TABLE dimSubCategoria (
    SubCategoriaID INT NOT NULL PRIMARY KEY,
    SubCategoria VARCHAR(50) NOT NULL,
    CategoriaID INT NOT NULL,
    CONSTRAINT FK_SubCategoria_Categoria FOREIGN KEY (CategoriaID)
        REFERENCES dimCategoria(CategoriaID)
);
GO

CREATE TABLE dimProducto (
    ProductoID INT NOT NULL PRIMARY KEY,
    Producto VARCHAR(100) NOT NULL,
    SubCategoriaID INT NOT NULL,
    CostoEstandar MONEY NOT NULL DEFAULT 0,
    CONSTRAINT FK_Producto_SubCategoria FOREIGN KEY (SubCategoriaID)
        REFERENCES dimSubCategoria(SubCategoriaID)
);
GO

-- Dimensión Departamento (Taller de manufactura)
CREATE TABLE dimDepartamento (
    DepartamentoID INT NOT NULL PRIMARY KEY,
    Departamento VARCHAR(50) NOT NULL,
    CostoPorHoraEstandar MONEY NOT NULL DEFAULT 0
);
GO

-- Dimensión Turno
CREATE TABLE dimTurno (
    TurnoID INT NOT NULL PRIMARY KEY,
    Turno VARCHAR(50) NOT NULL,
    HoraInicio TIME NOT NULL,
    HoraFin TIME NOT NULL
);
GO

-- Dimensión Empleado (Supervisores y Vendedores)
CREATE TABLE dimEmpleado (
    EmpleadoID INT NOT NULL PRIMARY KEY,
    Empleado VARCHAR(150) NOT NULL,
    Cargo VARCHAR(50) NOT NULL,
    HorasAusencia SMALLINT NOT NULL DEFAULT 0
);
GO

-- Dimensión Proveedor
CREATE TABLE dimProveedor (
    ProveedorID INT NOT NULL PRIMARY KEY,
    Proveedor VARCHAR(100) NOT NULL
);
GO

-- Dimensión Territorio
CREATE TABLE dimTerritorio (
    TerritorioID INT NOT NULL PRIMARY KEY,
    Territorio VARCHAR(50) NOT NULL,
    Pais VARCHAR(50) NOT NULL,
    Grupo VARCHAR(50) NOT NULL
);
GO

--CREACION DE TABLAS DE ECHOS

-- Hecho 1: Mano de Obra
CREATE TABLE factManoDeObra (
    FechaID INT NOT NULL,
    DepartamentoID INT NOT NULL,
    TurnoID INT NOT NULL,
    NumeroOrden INT NOT NULL,
    SecuenciaOperacion SMALLINT NOT NULL,
    HorasReales DECIMAL(9,2) NOT NULL,
    CostoReal MONEY NOT NULL,
    CostoPlanificado MONEY NOT NULL,
    DesviacionCosto MONEY NOT NULL,
    CONSTRAINT FK_ManoObra_Fecha FOREIGN KEY (FechaID) REFERENCES dimFecha(FechaID),
    CONSTRAINT FK_ManoObra_Departamento FOREIGN KEY (DepartamentoID) REFERENCES dimDepartamento(DepartamentoID),
    CONSTRAINT FK_ManoObra_Turno FOREIGN KEY (TurnoID) REFERENCES dimTurno(TurnoID)
);
GO

-- Hecho 2: Merma de Producción
CREATE TABLE factMermaProduccion (
    FechaID INT NOT NULL,
    ProductoID INT NOT NULL,
    DepartamentoID INT NOT NULL,
    TurnoID INT NOT NULL,
    SupervisorID INT NOT NULL,
    NumeroOrden INT NOT NULL,
    CantidadOrdenada INT NOT NULL,
    CantidadDesechada INT NOT NULL,
    ImpactoFinanciero MONEY NOT NULL,
    CONSTRAINT FK_Merma_Fecha FOREIGN KEY (FechaID) REFERENCES dimFecha(FechaID),
    CONSTRAINT FK_Merma_Producto FOREIGN KEY (ProductoID) REFERENCES dimProducto(ProductoID),
    CONSTRAINT FK_Merma_Departamento FOREIGN KEY (DepartamentoID) REFERENCES dimDepartamento(DepartamentoID),
    CONSTRAINT FK_Merma_Turno FOREIGN KEY (TurnoID) REFERENCES dimTurno(TurnoID),
    CONSTRAINT FK_Merma_Supervisor FOREIGN KEY (SupervisorID) REFERENCES dimEmpleado(EmpleadoID)
);
GO

-- Hecho 3: Productividad de Ventas
CREATE TABLE factProductividadVentas (
    FechaID INT NOT NULL,
    EmpleadoID INT NOT NULL,
    TerritorioID INT NOT NULL,
    NumeroVenta INT NOT NULL,
    MontoVenta MONEY NOT NULL,
    CostoSalarial MONEY NOT NULL,
    Comision MONEY NOT NULL,
    CONSTRAINT FK_ProdVentas_Fecha FOREIGN KEY (FechaID) REFERENCES dimFecha(FechaID),
    CONSTRAINT FK_ProdVentas_Empleado FOREIGN KEY (EmpleadoID) REFERENCES dimEmpleado(EmpleadoID),
    CONSTRAINT FK_ProdVentas_Territorio FOREIGN KEY (TerritorioID) REFERENCES dimTerritorio(TerritorioID)
);
GO

-- Hecho 4: Retrasos de Producción
CREATE TABLE factRetrasosProduccion (
    FechaID INT NOT NULL,
    ProductoID INT NOT NULL,
    DepartamentoID INT NOT NULL,
    SupervisorID INT NOT NULL,
    NumeroOrden INT NOT NULL,
    DiasRetraso INT NOT NULL,
    OrdenRetrasada TINYINT NOT NULL,
    DiasAusencia DECIMAL(7,2) NOT NULL,
    CONSTRAINT FK_Retrasos_Fecha FOREIGN KEY (FechaID) REFERENCES dimFecha(FechaID),
    CONSTRAINT FK_Retrasos_Producto FOREIGN KEY (ProductoID) REFERENCES dimProducto(ProductoID),
    CONSTRAINT FK_Retrasos_Departamento FOREIGN KEY (DepartamentoID) REFERENCES dimDepartamento(DepartamentoID),
    CONSTRAINT FK_Retrasos_Supervisor FOREIGN KEY (SupervisorID) REFERENCES dimEmpleado(EmpleadoID)
);
GO

-- Hecho 5: Compras a Proveedores
CREATE TABLE factComprasProveedores (
    FechaID INT NOT NULL,
    ProductoID INT NOT NULL,
    ProveedorID INT NOT NULL,
    NumeroOrdenCompra INT NOT NULL,
    NumeroDetalleCompra INT NOT NULL,
    CantidadComprada INT NOT NULL,
    MontoCompra MONEY NOT NULL,
    CostoEstandar MONEY NOT NULL,
    VariacionCosto MONEY NOT NULL,
    MargenContribucion MONEY NOT NULL,
    CONSTRAINT FK_Compras_Fecha FOREIGN KEY (FechaID) REFERENCES dimFecha(FechaID),
    CONSTRAINT FK_Compras_Producto FOREIGN KEY (ProductoID) REFERENCES dimProducto(ProductoID),
    CONSTRAINT FK_Compras_Proveedor FOREIGN KEY (ProveedorID) REFERENCES dimProveedor(ProveedorID)
);
GO
