# Matriz de pruebas implementadas actualmente

**Fecha de inspección:** 14/11/2026  
**Revisiones inspeccionadas:** backend `develop` `7cdbcbf`; frontend `develop` `4ed5120`.  
**Regla de alcance:** esta matriz contiene solo pruebas, scripts y funcionalidades presentes en esos dos `develop`. No incluye login, JWT, RBAC, despacho web, confirmación de entrega desde móvil ni funcionalidades de ramas no fusionadas.

## 1. Lectura correcta de estados

| Estado | Significado |
|---|---|
| Implementada | El archivo y el comando/suite existen en la revisión inspeccionada. No significa que se haya ejecutado hoy. |
| Ejecutable con ambiente | Existe, pero requiere Docker/PostgreSQL/API/datos reales. |
| Bloqueada por ambiente | Existe, pero el equipo local no tiene los componentes necesarios para ejecutarla. |
| No implementada | No se registra como prueba actual ni se incluye en las tablas de cobertura. |

## 2. Funcionalidades implementadas que se prueban

| Área | Implementado actualmente | Fuera del alcance actual |
|---|---|---|
| Backend | Zonas, pedidos, rutas, repartidores, asignación, pedidos tardíos, movimientos/reordenamiento, estados y cierre de rutas. | Login, JWT, RBAC y gestión de sesiones. |
| Algoritmo | `zona_hora_v1`: agrupa pedidos pendientes por fecha/zona, ordena por hora e ID y parte por capacidad. | Optimización por distancia, mapas, geocodificación y ventanas estrictas. |
| Web | Registro/listado/filtros/detalle de pedidos y zonas. | Despacho web de rutas y ajustes operativos en la rama `develop`. |
| Móvil | Consulta Android de ruta asignada y paradas, con carga/vacío/error. | Cambio de estados desde móvil, login, GPS y mapas. |

## 3. Pruebas rigurosas del algoritmo de rutas

Estas suites son las pruebas de mayor prioridad porque validan persistencia, transacciones y decisiones del algoritmo con PostgreSQL real; no son pruebas propuestas para el futuro.

| ID | Archivo existente | Entrada / acción cubierta | Resultado esperado comprobado | Tipo | Estado |
|---|---|---|---|---|---|
| ALG-01 | `backend/test/integration/sprint02/routes.integration.test.ts` | Pedidos de un día, dos zonas y capacidad 4. | Separa zonas, respeta el lote 4+1 y no duplica pedidos. | Integración API + PostgreSQL | Implementada; ejecutable con ambiente |
| ALG-02 | Mismo archivo | Misma clave de idempotencia, clave nueva sin pedidos y payload distinto. | Replay estable; no crea rutas duplicadas; conflicto 409 sin cambios. | Integración/transacción | Implementada; ejecutable con ambiente |
| ALG-03 | Mismo archivo | Sin pendientes, capacidad 1 y zona inactiva. | No crea ruta vacía; una ruta por pedido cuando capacidad es 1; ignora zona inactiva. | Integración/bordes | Implementada; ejecutable con ambiente |
| ALG-04 | Mismo archivo | Dos planificaciones concurrentes del mismo día con claves distintas. | Ningún pedido se asigna dos veces. | Integración/concurrencia | Implementada; ejecutable con ambiente |
| ALG-05 | `backend/test/integration/sprint03/route-operations.integration.test.ts` | Mover pedido a ruta compatible y reordenar lista completa. | Sale del origen, entra al destino al final; orden observable estable; sin duplicado. | Integración API + PostgreSQL | Implementada; ejecutable con ambiente |
| ALG-06 | Mismo archivo | Zona/fecha/cupo incompatibles, ruta iniciada y lista de reordenamiento incompleta. | Rechazo sin cambios parciales ni modificación de ruta iniciada. | Integración/invariantes | Implementada; ejecutable con ambiente |
| ALG-07 | Mismo archivo | Dos movimientos simultáneos al último cupo. | Solo uno se confirma; el otro se rechaza; nunca se excede capacidad. | Integración/concurrencia | Implementada; ejecutable con ambiente |
| ALG-08 | Mismo archivo | Pedido tardío: ruta con cupo, nueva ruta con repartidor o sin alternativa. | Inserta, crea ruta o conserva pendiente con `NO_AVAILABLE_COURIER`; replay idempotente. | Integración/regla de negocio | Implementada; ejecutable con ambiente |
| ALG-09 | Mismo archivo | Dos pedidos tardíos simultáneos con un solo cupo. | Uno entra y uno espera; no hay sobrecapacidad. | Integración/concurrencia | Implementada; ejecutable con ambiente |
| ALG-10 | `backend/test/unit/route-domain.test.ts` | Capacidad, ocupación, paradas duplicadas y resumen/detalle de ruta. | La entidad rechaza capacidad inválida, saturación y pedidos duplicados; conserva invariantes internas. | Unitaria existente | Implementada |

## 4. API y persistencia implementadas

| ID | Archivo existente | Cobertura verificable | Tipo | Estado |
|---|---|---|---|---|
| API-01 | `backend/test/integration/health.test.ts` | Health 200; CORS solo permite el origen Vite configurado y rechaza otro origen. | Integración HTTP | Implementada |
| API-02 | `backend/test/integration/zones.integration.test.ts` | Alta/consulta de zonas; vacío, espacios, tipo inválido, duplicado, UUID inválido y 404. | Integración API + PostgreSQL | Implementada; ejecutable con ambiente |
| API-03 | `backend/test/integration/orders.integration.test.ts` | Alta de pedido, dirección/zona inválida, fecha de entrega actual, auditoría y filtros por fecha/zona. | Integración API + PostgreSQL | Implementada; ejecutable con ambiente |
| API-04 | `backend/test/integration/api.integration.test.ts` | 404 JSON, JSON malformado, CORS `Idempotency-Key`, servidor unificado y flujo zona→pedido→ruta→repartidor→asignación→ruta del repartidor. | Integración de sistema backend | Implementada; ejecutable con ambiente |
| API-05 | `backend/test/integration/sprint02/couriers.integration.test.ts` | Alta, disponibilidad, paginación, asignación, consulta de ruta, errores y dos repartidores compitiendo. | Integración API + PostgreSQL | Implementada; ejecutable con ambiente |
| API-06 | `backend/test/integration/sprint03/deliveries.integration.test.ts` | Consulta, transición recogido→en_camino→entregado, historial/outbox, replay, cierre, actor, versión y competencia concurrente. | Integración API + PostgreSQL | Implementada; ejecutable con ambiente |
| API-07 | `backend/test/integration/sprint02/routes.integration.test.ts` | Listado/filtros/paginación/detalle, JSON malformado, cuerpo >32 KB, campos extra y 503 de persistencia. | Integración API + PostgreSQL | Implementada; ejecutable con ambiente |
| API-08 | `backend/test/integration/sprint03/route-operations.integration.test.ts` | 404, 400, 503 y preservación de endpoints S2 durante movimientos, reordenamiento y pedidos tardíos. | Integración API + PostgreSQL | Implementada; ejecutable con ambiente |

## 5. Pruebas de cliente implementadas

| ID | Archivo existente | Flujo cubierto | Estado real |
|---|---|---|---|
| WEB-01 | `frontend/cypress/e2e/sprint02-order-detail.cy.js` | Crea zona/pedido por API, conserva filtros en URL, abre detalle, recarga, vuelve al listado y muestra pedido inexistente/inválido. | Implementada, pero `frontend/develop` no declara Cypress ni su configuración en `package.json`; no es ejecutable reproduciblemente hasta restaurar esa configuración. |
| MOB-01 | `frontend/mobile/e2e/assigned-route.e2e.js` | Ingresa URL/UUID de repartidor y muestra ruta/paradas desde `GET /couriers/{id}/route`. | Implementada; bloqueada localmente por falta de Android SDK, `ANDROID_HOME`, `adb`, AVD y API/DB de prueba. |
| MOB-02 | `frontend/mobile/src/features/assigned-route/presentation/components/AssignedRouteScreen.tsx` | Estados visuales de carga, sin ruta y error/reintento. | Implementada en la aplicación; no hay prueba E2E separada de esos tres estados. |

## 6. Calidad, seguridad y rendimiento implementados

| ID | Script/archivo existente | Qué verifica | Estado |
|---|---|---|---|
| QLT-01 | `backend` scripts `typecheck`, `typecheck:test`, `lint`, `build` | Tipos, lint y compilación del backend. | Implementado; ejecutable localmente. |
| QLT-02 | `frontend` scripts `typecheck`, `build` | Tipos y compilación Vite de la web. | Implementado; ejecutable localmente. |
| QLT-03 | `frontend/mobile` scripts `typecheck`, `lint` | Tipos y ESLint de la app Android. | Implementado; ejecutable localmente. |
| PERF-01 | `backend/scripts/k6/smoke.k6.js` y script `test:load` | Smoke HTTP de endpoints implementados. | Implementado; requiere k6, API y datos de prueba. |
| PERF-02 | `backend/scripts/seed-volume.mjs` | Generación de datos sintéticos para volumen. | Implementado; requiere entorno PostgreSQL autorizado. |
| PERF-03 | `backend/scripts/k6/san-valentin-stress.k6.js` y `test:stress` | Estrés de registro, consultas y health/listados con métricas k6. | Implementado; requiere k6, API y datos de prueba. |
| SEC-01 | `backend/scripts/security/run-zap-baseline.mjs` | ZAP baseline/DAST contra la API levantada. | Implementado; requiere API objetivo y entorno seguro. |

## 7. Comandos existentes

| Área | Comando existente | Uso |
|---|---|---|
| Backend | `npm run test:integration:postgres` | Ejecuta integración contra PostgreSQL temporal según el runner del backend. |
| Backend | `npm run test:unit` | Ejecuta las unitarias existentes, incluidas las invariantes de `route-domain`. |
| Backend | `npm run db:seed:volume` | Carga datos sintéticos de volumen. |
| Backend | `npm run test:load` / `npm run test:stress` | Ejecuta scripts k6 existentes. |
| Backend | `npm run test:security:zap` | Ejecuta baseline ZAP existente. |
| Frontend web | `npm run typecheck` / `npm run build` | Verifica tipos y build Vite. |
| Frontend móvil | `npm run typecheck` / `npm run lint` | Verifica tipo y lint del proyecto móvil. |
| Frontend móvil | `npm run build:android:test` / `npm run test:e2e` | Build y Detox existentes; requieren Android SDK/AVD y API real. |

## 8. Evidencia APE4 que debe generarse al ejecutar

La guía APE4 pide que cada ejecución incluya entradas, acciones, resultado esperado, criterio de aceptación, resultado obtenido, incidente si ocurre y conclusión. Para cada fila que se ejecute, registrar además SHA backend/frontend, versión de PostgreSQL, fixture/semilla, comandos, logs/reportes y estado **Aprobado**, **Fallido** o **Bloqueado**. Esta matriz no cambia el estado de ninguna prueba por la sola inspección de archivos.
