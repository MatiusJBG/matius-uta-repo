-- ===========================================================================
-- Tareas Execute SQL Task del flujo de control
-- Conexion: OLEDB_Destino_AdventureWorksDW_ETL  (AdventureWorksDW_ETL_APE)
-- ===========================================================================

-- SQL_Limpiar_Tablas_Destino  (etapa 1: carga idempotente)
DELETE FROM dbo.FactResumenAnualTerritorio;
DELETE FROM dbo.FactVentasInternet_MargenModerado;
DELETE FROM dbo.FactVentasInternet_MargenAlto;
DELETE FROM dbo.DimCliente;
DELETE FROM dbo.DimProducto;
DELETE FROM dbo.DimTerritorio;

-- SQL_Registrar_Auditoria_ETL  (etapa 5: conteo real y estado EXITOSO)
INSERT INTO dbo.ETL_AuditoriaCarga (
    PaqueteNombre, FechaEjecucion, FilasTerritorio, FilasProducto,
    FilasCliente, FilasVentasMargenAlto, FilasVentasMargenMod, FilasResumenAnual, Estado
)
SELECT
    N'ETL_AdventureWorksDW',
    GETDATE(),
    (SELECT COUNT(*) FROM dbo.DimTerritorio),
    (SELECT COUNT(*) FROM dbo.DimProducto),
    (SELECT COUNT(*) FROM dbo.DimCliente),
    (SELECT COUNT(*) FROM dbo.FactVentasInternet_MargenAlto),
    (SELECT COUNT(*) FROM dbo.FactVentasInternet_MargenModerado),
    (SELECT COUNT(*) FROM dbo.FactResumenAnualTerritorio),
    N'EXITOSO';
