# Adventure Works Cycles — Solución de Soporte de Decisiones (BI)

Solución integral de Inteligencia de Negocios para diagnosticar la erosión de márgenes operativos de **Adventure Works Cycles**, auditar la rentabilidad real por línea de producto, evaluar el cumplimiento de cuotas de ejecutivos B2B y proyectar el riesgo de abandono de clientes corporativos.

---

## 1. Arquitectura y Estructura del Workspace

```text
SSD/
├── sql/
│   ├── 01_DDL_Create_DataMart.sql           # Creación de BD AdventureWorks_BI_DM, esquema bi, estrella e índices
│   ├── 02_DML_Load_DataMart.sql             # Carga ETL idempotente con LEAD() en ProductCostHistory y control NULL
│   └── 03_Verify_SQL_Quality_And_Plans.sql  # Auditoría de cero duplicidad, cuadre OLTP, NULLs y STATISTICS IO/TIME
├── powerbi/
│   ├── AdventureWorks_Rentabilidad.pbip     # Proyecto Power BI conectado a .\TABULAR (AdventureWorks_BI_DM)
│   ├── AdventureWorks_Rentabilidad.SemanticModel/  # Modelo Estrella en TMDL (11 tablas, 10 rel. 1:N, 39 DAX, 5 RLS)
│   └── AdventureWorks_Rentabilidad.Report/         # Reporte PBIR de 4 páginas (1920x1080, Fluent2)
├── scripts/
│   ├── build_pbip.ps1                       # Generador reproducible del proyecto .pbip (TOM/TMDL + PBIR)
│   └── verify_model_dax_rls.ps1             # Pruebas automatizadas en motor Tabular de DAX y los 5 roles RLS
└── README.md
```

---

## 2. Scripts SQL (DDL / DML) y Calidad de Datos (35%)

Los scripts se ejecutan contra la instancia SQL Server **`.\TABULAR`** sobre la base transaccional **`AdventureWorks2025`**, generando el Data Mart **`AdventureWorks_BI_DM`** (esquema `bi`):

1. **Ausencia total de duplicidad al cruzar `Production.ProductCostHistory`:**
   - En `AdventureWorks2025`, `ProductCostHistory` contiene `395` registros históricos para `293` productos (`195` activos con `EndDate IS NULL` y `98` descontinuados con `EndDate` cerrado) y existen **64 líneas de pedido vendidas posteriores al `EndDate`** de descontinuación.
   - En `02_DML_Load_DataMart.sql`, los costos históricos (y precios de lista de `ProductListPriceHistory`) se normalizan en la tabla temporal indexada `#CostIntervals` mediante `ROW_NUMBER()` y `LEAD(StartDate)` generando **intervalos semiabiertos `[EffectiveFrom, EffectiveTo)` mutuamente excluyentes**, con fallback `COALESCE(ci.StandardCost, p.StandardCost, 0)`.
   - **Validación automática (`THROW` si falla):** `AdventureWorks2025.Sales.SalesOrderDetail` = **`121,317` filas** vs `bi.FactSales` = **`121,317` filas** (`0` duplicados, cuadre exacto de `$109,846,381.40` vs `$109,846,381.43` por redondeo de `NUMERIC(38,6)` a `DECIMAL(18,4)`).
2. **Manejo explícito de `NULL`:**
   - `SalesPersonID IS NULL` en pedidos Online (`60,398` líneas) mapeado al miembro sustituto `SalesPersonKey = -1` (`Canal Online / Sin Ejecutivo`).
   - `ProductLine`, `Class`, `Style`, `Color`, `Subcategory` y `Category` nulos mapeados a etiquetas explícitas (`'Sin Línea'`, `'Sin Categoría'`, etc.).
   - Gerentes regionales (`274`, `285`, `287`) sin `TerritoryID` en OLTP asignados a territorios gerenciales (`-10`, `-20`, `-30`) para alinear sus cuotas con sus regiones.
   - División segura de prorrateo de flete e impuestos mediante `NULLIF(soh.SubTotal, 0)`.
   - Deduplicación canónica de `Sales.Customer` por `StoreID` (eliminando filas *shell* con `PersonID IS NULL` y 0 pedidos) dejando exactamente **`701` tiendas corporativas B2B** y **`18,484` consumidores B2C** (`19,185` registros).
3. **Eficiencia en planes de ejecución:**
   - Índices de cobertura (`INCLUDE`) en `bi.FactSales`, predicados SARGables con enteros `OrderDateKey` y materialización indexada `#CostIntervals` (`PRIMARY KEY CLUSTERED (ProductID, EffectiveFrom, EffectiveTo)`).
   - La consulta analítica de 2 años sobre `bi.FactSales` + 3 dimensiones se ejecuta en **`109 ms` (CPU y elapsed)** con **`825` lecturas lógicas** y **`0` derrames en `tempdb` (`Worktable=0, Workfile=0`)**.

---

## 3. Modelo Estrella, DAX y Transición de Contexto (35%)

- **Esquema Estrella puro:** Dimensiones desnormalizadas (`DimDate`, `DimProduct`, `DimCustomer`, `DimSalesPerson`, `DimTerritory`, `DimChannel`, `DimSpecialOffer`) conectadas por **10 relaciones activas `1:N` unidireccionales** hacia `FactSales` y `FactSalesQuota` (sin AutoDateTime, sin relaciones bidireccionales ni copo de nieve).
- **Tabla desconectada `DimRiesgoSegmento` + Tabla `_Medidas` (`39` medidas DAX):** Todas las métricas calculadas emplean variables **`VAR ... RETURN`**, división segura **`DIVIDE`** y **transición de contexto explícita/implícita** (`FILTER(VALUES(...), CALCULATE(...))` y `SUMX(VALUES(...), [Medida])`), por ejemplo:
  - `Productos en Pérdida` y `Pérdida Operativa Productos Críticos`
  - `Ejecutivos Sobre Meta`
  - `Tiendas en Riesgo Alto o Crítico`, `Ingresos Históricos en Riesgo`, `Proyección Ingreso Anual en Riesgo`
  - `Tiendas por Segmento Riesgo` e `Ingresos Históricos por Segmento`

---

## 4. Hallazgos de Negocio (Storytelling) y RLS (30%)

### ¿Por qué cae el margen operativo si crecen los ingresos brutos?

| Año | Ingresos Brutos | Ingresos Netos | Margen Bruto % | Margen Operativo % | Variación YoY | SKUs en Pérdida |
|---|---:|---:|---:|---:|---:|---:|
| **2022** | $14,565,499 | $14,561,052 | 13.61% | **10.74%** | — | 24 (-$60,956) |
| **2023** | $31,791,510 | $31,604,922 | 9.33% | **6.38%** | **-4.35 pp** | 32 (-$604,828) |
| **2024** | $43,971,461 | $43,671,890 | 9.63% | **6.72%** | +0.33 pp | 66 (-$1,063,993) |
| **2025 (H1)** | $20,045,419 | $20,008,518 | 17.10% | **14.30%** | +7.58 pp | 35 (-$117,377) |

1. **Causa raíz — Canal Corporativo B2B de Bicicletas:** Mientras **Bicicletas Online B2C** genera **+$10,797,843** de utilidad operativa (`+38.13%` de margen), **Bicicletas Corporativo B2B** acumuló **$66,333,028** en ventas netas con una **pérdida operativa de -$3,002,600 (`-4.53%`)** debido a:
   - Alza promedio de **`+16.80%`** en costos estándar de bicicletas (`28` de `28` ajustes al alza en `ProductCostHistory`).
   - Brecha de precio mayorista frente a lista (`$46,891,618` en Bicicletas B2B) sumada a descuentos por volumen/liquidación (`$494,641` en Bicicletas B2B) y absorción de flete (~3% de ventas netas).
   - El repunte de 2025 H1 responde a un cambio de mezcla hacia ventas **Online B2C** (Accesorios al `60.1%` operativo y Bicicletas al `38.1%`).
2. **Cumplimiento de cuotas B2B:** Entre `FY2023` y `FY2025` el cumplimiento agregado se mantiene entre **`83.9%` y `84.3%`** (`$80.49M` ejecutado vs `$95.71M` cuota), reflejando metas trimestrales exigentes.
3. **Riesgo de abandono corporativo (701 tiendas B2B):** Se identificaron **`179` cuentas en riesgo Alto o Crítico (`>180` días sin compra)** que concentran **`$13,300,394`** en ingresos históricos y **`$4,305,875`** de exposición anual proyectada (`146` Críticas `>365d` y `33` Altas `181-365d`).

### Validación Comprobada de Row-Level Security (RLS)

| Rol / Identidad Simulada | Ejecutivos Visibles | Territorios | Líneas FactSales | Ingresos Netos | Cuota Asignada | Tiendas B2B (Alto/Crítico) |
|---|---:|---:|---:|---:|---:|---:|
| `Junta_Directiva` | 18 | 14 | 121,317 | $109,846,381.42 | $95,714,000.00 | 701 (179) |
| `Ejecutivo_Dinamico` (`michael9@adventure-works.com`) | 1 | 14 | 7,069 | $9,293,903.01 | $11,162,000.00 | 118 (72) |
| `Ejecutivo_Dinamico` (`adventure-works\linda3`) | 1 | 14 | 7,107 | $10,367,007.43 | $11,786,000.00 | 69 (26) |
| `Region_NorthAmerica` | 18 | 7 | 79,217 | $79,353,361.18 | $74,588,000.00 | 541 (166) |
| `Region_Europe` | 18 | 4 | 27,042 | $19,837,684.28 | $19,234,000.00 | 120 (11) |
| `Region_Pacific` | 18 | 2 | 15,058 | $10,655,335.96 | $1,892,000.00 | 40 (2) |

---

## 5. Uso en Power BI Desktop

1. Abre [AdventureWorks_Rentabilidad.pbip](file:///c:/Users/Matius/Desktop/Universidad/SSD/powerbi/AdventureWorks_Rentabilidad.pbip) en **Power BI Desktop**.
2. Al abrir un proyecto `.pbip` por primera vez, haz clic en **Actualizar (Refresh)** en la cinta *Inicio* y acepta la conexión de Windows a `.\TABULAR` (`AdventureWorks_BI_DM`) para cargar en memoria las `121,317` filas en los 4 tableros.
3. Para probar **RLS en vivo** dentro de Power BI Desktop:
   - Ve a **Modelado → Ver como (`View as`)**.
   - Prueba `Region_NorthAmerica`, `Region_Europe` o `Region_Pacific`.
   - Para RLS dinámico, marca **`Ejecutivo_Dinamico`** + **`Otro usuario`** e ingresa por ejemplo `michael9@adventure-works.com` o `adventure-works\linda3`.
4. Si necesitas entregar un archivo único `.pbix`, en Power BI Desktop usa **Archivo → Guardar como → `.pbix`** tras actualizar los datos.
