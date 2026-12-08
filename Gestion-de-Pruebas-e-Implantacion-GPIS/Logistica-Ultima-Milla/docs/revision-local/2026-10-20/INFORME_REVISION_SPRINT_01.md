# Revisión de entregas · Sprint 1 · 20/10/2026

## Veredicto

**El incremento no está completo ni listo para aceptación.** Se actualizaron ambos clones correctamente y se revisó la implementación, pero existen bloqueos reproducibles de instalación/contrato/configuración y faltan entregas de calidad/sistema. No se modificó el código entregado ni sus lockfiles; no se creó commit, push ni PR.

## 1. Actualización Git

| Repositorio | Rama | Antes | Después | Resultado |
|---|---|---|---|---|
| Backend | develop | 3867916 | 3fa336d08ef457958484a6012be93bcb4973e119 | git pull --ff-only: fast-forward, exit 0 |
| Frontend | develop | 99133c6 | 83bf08d8fb6ecdfa067f4525299c0f8fd7424f91 | git pull --ff-only: fast-forward, exit 0 |

Ambos árboles estaban limpios antes de actualizar. Al terminar la inspección se confirmó git diff sin cambios y HEAD...origin/develop = 0/0. GitHub fue accesible tras ejecutar la actualización fuera de la restricción de red inicial. Las comprobaciones abarcan estas revisiones de develop, no otras ramas sin integrar ni futuros commits.

## 2. Evidencia de ejecución actual

Entorno: Windows, Node 24.19.0 y npm 11.12.1. El Node global era 26.0.0, fuera del rango declarado; para comprobaciones se invocó explícitamente Node 24 y npm-cli.js, con PATH de procesos hijo ajustado. No se cambió la instalación global.

| Comprobación | Resultado | Alcance |
|---|---|---|
| Frontend npm ci | exit 0; 23 paquetes | Instalación del lockfile original |
| Frontend typecheck | exit 0 | TypeScript |
| Frontend build | exit 0; 64 módulos transformados | Generación de dist |
| Frontend servidor Vite | Escucha en 127.0.0.1:5173 | Interfaz accesible; no implica flujo de negocio correcto |
| Backend npm ci original | exit 1, EUSAGE | Faltan @emnapi/core@1.11.3 y @emnapi/runtime@1.11.3 en lockfile |
| Backend en copia diagnóstica | npm install y luego npm ci: exit 0 | Lockfile regenerado solo en copia, 29 líneas añadidas/15 retiradas; no se aplicó al clon |
| Copia backend typecheck/typecheck:test/lint/build | Los cuatro exit 0 | Código idéntico a la revisión, pero dependencias resueltas con lockfile de diagnóstico |
| Verificación de paquete DB | 10 archivos presentes | db:verify comprueba existencia; no verifica motor ni contenido |
| API diagnóstica sin DATABASE_URL | GET /health = 200; GET /zones = 404 | Comprobación HTTP del arranque, sin DB ni persistencia falsa |
| Preflight Origin 127.0.0.1:5173 con WEB_ORIGIN localhost:5173 | 403 | Configuración de ejemplo incompatible con URL de Vite |
| Preflight Origin localhost:5173 | 204 | Coincidencia exacta permitida |
| Docker | No logró responder; pipe ausente/no disponible tras solicitar inicio Desktop | No se ejecutaron SQL ni aceptación API/PostgreSQL |
| SonarQube actual | No accesible en puerto 9000 en la comprobación | No se reprodujo análisis Sonar |

No se ejecutaron pruebas unitarias ni la regresión HTTP en memoria como sustituto de PostgreSQL. Tampoco se indujeron mutaciones en el código de los integrantes para medir cobertura: la aceptación real no pudo ejecutarse. Los scripts SQL y las bases de desarrollo no se modificaron.

La copia diagnóstica está en `tmp/revision-local-2026-10-20/backend-diagnostico`, fuera de los dos repositorios. Sus resultados permiten separar errores de código de la instalación defectuosa, pero no aprueban la reproducibilidad de la entrega original.

## 3. Hallazgos prioritarios

### P1 · Frontend ignora el formato real de los listados

Archivos frontend: `src/features/zones/infrastructure/http/httpZoneRepository.ts:16` y `src/features/orders/infrastructure/http/httpOrderGateway.ts:32`. Los gateways aceptan array, data o zones/orders y devuelven [] para cualquier otra forma. Backend devuelve `{ items }` en `src/modules/zones/presentation/http/zone.controller.ts:63` y `src/modules/orders/presentation/http/order.controller.ts:67`; el contrato OpenAPI también define items.

Impacto: después de recargar o actualizar, los registros desaparecen de la vista aunque continúen en DB. Al abrir Pedidos, las zonas se recuperan mediante el gateway y quedan vacías: el formulario puede quedar deshabilitado. Esto bloquea el criterio central de CP-015. La causa se verifica por lectura cruzada de productores/consumidores; no se afirma ejecución completa con DB.

Corrección propuesta: Alexis debe mapear el sobre canónico items en ambos adaptadores y rechazar respuestas incompatibles de forma explícita. Repetir CP-015 contra la API real. No ampliar backend para múltiples formatos improvisados ni borrar datos para intentar corregir la UI.

### P1 · Backend no admite instalación limpia reproducible

`package-lock.json` no satisface la resolución validada por npm 11.12.1: faltan @emnapi/core y @emnapi/runtime en la ubicación requerida. npm ci original falla antes de completar la instalación. La instalación y regeneración en copia diagnóstica sí permitió npm ci y los cuatro checks, con el mismo código de aplicación.

Corrección propuesta: responsable backend debe regenerar/revisar el lockfile con Node 24/npm 11, revisar el diff y comprobar npm ci en un árbol limpio. No usar --force ni subir la copia diagnóstica sin revisión. Este informe no cambió el lockfile del clon.

### P1 de configuración · Valores iniciales CORS no coinciden con Vite

Backend `.env.example` indica WEB_ORIGIN=http://localhost:5173. Frontend inicia Vite en 127.0.0.1:5173 y su README dirige a ese host. `src/bootstrap/create-app.ts:23` compara igualdad exacta. La reproducción HTTP real del preflight dio 403 para 127.0.0.1 y 204 para localhost.

Corrección propuesta: alinear la configuración y documentación de ambos. El manual de usuario utiliza WEB_ORIGIN=http://127.0.0.1:5173 y VITE_API_BASE_URL=http://127.0.0.1:3000. No desactivar CORS ni sustituirlo por wildcard para ocultar el problema. Este fallo se puede resolver con configuración; no obliga a cambiar la lógica de CORS.

### P2 · Las consultas de pedidos ocultan fallos

`httpOrderGateway.ts` captura cualquier error de consulta y devuelve []; `presentation/hooks/useOrders.ts` también silencia fallos de carga. La web puede informar «No hay pedidos» cuando la API está caída, responde 500 o el contrato es incompatible.

Corrección propuesta: propagación de errores técnicos desde el gateway y estado de error explícito en presentación. Un estado vacío solo corresponde a una respuesta válida con cero elementos.

### P2 · Composición concreta dentro de presentación frontend

`features/zones/presentation/hooks/useZones.ts:4` importa defaultZoneRepository, y `features/orders/presentation/hooks/useOrders.ts:4/7` importa ambos gateways concretos. Los hooks crean casos de uso y recurren a singletons de infraestructura; bootstrap/app.tsx solo monta vistas, sin inyectarlos.

Impacto: contradice la dependencia hacia dentro y composition root explícito de la arquitectura acordada. Tener las carpetas correctas no basta.

Corrección propuesta: construir gateways/casos en bootstrap y pasarlos a vistas/hooks mediante props o contexto de servicios tipados. Mantener los puertos en las capas internas; no añadir un service locator global ni otra implementación HTTP.

### P2 · Dominio Zones depende de Node y reloj global

Backend `src/modules/zones/domain/zone.entity.ts:1` importa node:crypto; Zone.create genera UUID y lee new Date() incluso durante rehidratación. Contradice la independencia de runtime/reloj exigida al núcleo. Orders está mejor separado: rehidrata metadatos de persistencia.

Corrección propuesta: separar preparación de una zona nueva de la rehidratación y recibir identidad/metadatos desde el adaptador o puertos de aplicación, manteniendo el contrato observable del API. Revisar junto a Jhon/Cristian.

## 4. Entregas faltantes frente al Sprint

- Frontend no tiene `docs/contracts/openapi.yaml` ni archivo de revisión/hash. Está consumiendo suposiciones distintas del contrato canónico backend.
- Frontend no tiene ESLint/Sonar configurados ni scripts de análisis. No hay evidencia estática de ambos repositorios para CP-016.
- No hay Cypress ni scripts/configuración de sistema frontend: T24 sigue pendiente. El manual permite una comprobación manual, que no se presenta como automatización existente.
- No existen workflows GitHub Actions en los dos develop revisados. El README backend explica que el workflow anterior fue retirado por depender del paquete DB externo; además documenta un bloqueo previo de facturación/cuota. No se verificó la cuenta remota y no se asume que ese bloqueo siga vigente: la ausencia de workflows actual sí está comprobada.
- Frontend no implementa controles de filtrado fecha/zona ni los parámetros en getAll. T18 queda incompleta frente a su tarea, aunque no se agrega un caso obligatorio de filtros al catálogo mínimo del enunciado.
- Frontend agrega restricciones de zona 2–50 caracteres y dirección 5–150, mientras backend permite texto no vacío. Deben acordarse o alinearse con el contrato; no convertirlas en requisitos académicos inventados.
- El esquema original no está versionado en backend: el diseño entregado usa `db-proyecto` externo por DATABASE_PACKAGE_DIR. En esta máquina están los diez archivos requeridos, pero ese paquete debe distribuirse y versionarse como artefacto reproducible. No se copió ni se generó otra cadena SQL.

## 5. Estado por responsabilidad

| Integrante | Entregado observable | Pendientes para aceptación |
|---|---|---|
| Cristian | Orders por capas, SQL parametrizado/transacciones, contrato OpenAPI, suite HTTP ampliada, evidencia histórica de integración/Sonar | Reproducibilidad lockfile; revisión real PostgreSQL en entorno activo; coordinación del contrato con frontend |
| Jhon | Zones por capas, tests de integración, configuración backend ESLint/Jest/Sonar | Ajustar independencia de dominio Zones; ejecutar integración real en esta revisión; colaborar en cierre estático |
| Alexis | UI, formularios, estados visuales, cliente HTTP y gateways; build/tipos pasan | items, errores, DI desde bootstrap, contrato versionado, análisis estático frontend, filtros acordados |
| Matías | Preparación previa informada y documentación | CI de ambos, Cypress, revisión de criterios y consolidación de seis resultados; no marcar las áreas de otros como Done por compilar |

La lectura de código no confirma todas las propiedades de SOLID, seguridad o concurrencia. No se hizo un benchmark ni auditoría exhaustiva de dependencias. El aviso npm de glob obsoleto no se convierte aquí en una vulnerabilidad explotable confirmada.

## 6. Estado de los casos en esta revisión

| Caso | Estado | Motivo |
|---|---|---|
| CP-003 | Bloqueado | Motor PostgreSQL no disponible y npm ci backend original falla |
| CP-005 | Bloqueado | Mismo bloqueo; no sustituir por repositorios en memoria |
| CP-009 | Bloqueado | No hay ejecución actual contra persistencia real |
| CP-010 | Bloqueado | No hay ejecución actual contra persistencia real |
| CP-015 | Bloqueado | Sin DB/instalación backend reproducible; además hay incompatibilidad items y Cypress ausente |
| CP-016 | Bloqueado/incompleto | Lint backend solo en copia diagnóstica; Sonar publicado de otro commit y análisis frontend ausente |

La evidencia backend publicada de Sonar se capturó el 18/10/2026 y declara el commit b943483b37e76a1e26b04a4faabc0fb813e246f1. Se reconoce como evidencia histórica de su autor, no como análisis nuevo del commit 3fa336d ni del frontend. No se borraron resultados históricos ni se falsificaron aprobaciones.

## 7. Orden recomendado de corrección

1. Responsable backend: corregir instalación reproducible y volver a comprobar lockfile.
2. Alexis: alinear items, errores y contrato versionado; usar CORS/URL consistentes.
3. Responsable del entorno: habilitar Docker y preparar la DB mediante su manual, conservando datos existentes.
4. Jhon/Cristian: ejecutar integración PostgreSQL real y revisar resultados; corregir arquitectura de Zones.
5. Alexis/Jhon: completar análisis frontend y coordinar revisión de arquitectura.
6. Matías: Cypress, workflows y cierre con evidencia de los seis casos y ambos commits.

La revisión no cambió código de aplicación, ramas ni versiones publicadas. No se solicitó al equipo ni a terceros por mensajes, no se publicó ninguna modificación. El manual de usuario está en docs/manual-usuario/MANUAL_PRUEBAS_LOCALES.md.
