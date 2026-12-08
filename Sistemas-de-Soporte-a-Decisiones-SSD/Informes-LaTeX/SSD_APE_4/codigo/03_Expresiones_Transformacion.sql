-- ===========================================================================
-- Expresiones de las transformaciones del paquete ETL_AdventureWorksDW.dtsx
-- ===========================================================================

-- DC_Calcular_Margen_Producto  (DFT_Carga_DimProducto)
MargenTeorico  : (DT_NUMERIC,18,4)(PrecioLista - CostoEstandar)
SegmentoPrecio : (DT_WSTR,20)(PrecioLista >= 1000 ? "Premium" : (PrecioLista >= 100 ? "Intermedio" : "Basico"))

-- DC_Segmentar_Ingreso_Cliente  (DFT_Carga_DimCliente)
SegmentoIngreso : (DT_WSTR,20)(IngresoAnual >= 80000 ? "Alto" : (IngresoAnual >= 40000 ? "Medio" : "Estandar"))

-- DC_Calcular_Rentabilidad  (DFT_Carga_FactVentasInternet)
UtilidadBruta   : (DT_NUMERIC,18,4)(MontoVenta - CostoTotal)
MargenPorcentaje: (DT_NUMERIC,10,4)(MontoVenta > 0 ? ((MontoVenta - CostoTotal) / MontoVenta) : 0)
FechaCargaETL   : (DT_DBTIMESTAMP)GETDATE()

-- CS_Clasificar_Margen  (DFT_Carga_FactVentasInternet)
Salida "MargenAlto"     : MargenPorcentaje >= (DT_NUMERIC,10,4)0.41
Salida por defecto      : MargenPorcentaje <  (DT_NUMERIC,10,4)0.41

-- AGG_Resumen_Anio_Territorio  (DFT_Resumen_Anual_Territorio)
Agrupar por : Anio, TerritoryKey
TotalLineas   : COUNT(*)
TotalUnidades : SUM(Cantidad)
VentasTotales : SUM(MontoVenta)
CostoTotal    : SUM(CostoTotal)
UtilidadTotal : SUM(UtilidadBruta)

-- DC_Ajustar_Tipos_Resumen  (DFT_Resumen_Anual_Territorio)
VentasTotales : (DT_NUMERIC,18,4)VentasTotales
CostoTotal    : (DT_NUMERIC,18,4)CostoTotal
UtilidadTotal : (DT_NUMERIC,18,4)UtilidadTotal
TotalLineas   : (DT_I8)TotalLineas
