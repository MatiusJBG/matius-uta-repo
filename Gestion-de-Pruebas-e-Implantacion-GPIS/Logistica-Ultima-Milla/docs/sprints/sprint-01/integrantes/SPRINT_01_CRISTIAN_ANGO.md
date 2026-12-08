# Sprint 01 · Cristian Ango

**Duración:** D1–D5. **Capacidad:** 15 h de tareas + 2 h de eventos + 3 h de reserva. **Estado actualizado:** entregas técnicas verificadas localmente; CI remoto y Review pendientes. Véase el reporte de cierre.

## 1. Resultado que debes entregar

Implementar pedidos y su contrato HTTP; revisar fechas y persistencia mediante los casos de integración existentes.

**Pruebas aplicables actualizadas:** análisis estático, integración y sistema, más regresiones unitarias/HTTP/DOM autorizadas por la solicitud posterior de revisión y corrección. La exclusión original de unitarias queda como antecedente y fue sustituida por esa instrucción directa. Se conserva la matriz de seis casos de aceptación. Volumen, carga y estrés siguen previstos para el producto completo con datos representativos.

## 2. Reglas generales

- Stack: Node.js/Express/Prisma/PostgreSQL en backend; React/Vite en frontend; TypeScript estricto en ambos.
- Clean Architecture: Domain contiene reglas puras; Application, casos y puertos; Infrastructure, adaptadores; Presentation, HTTP/UI. Bootstrap compone e inyecta. El núcleo no importa frameworks, ORM, SQL, HTTP ni configuración global.
- SOLID se comprueba mediante revisión de responsabilidades, puertos mínimos, semántica de adaptadores e inyección; no mediante suites aisladas. No admitir ciclos ni saltos de capas.
- Un propietario por pieza: Cristian implementa Orders/contrato HTTP y revisa propuestas SQL; Jhon, Zones e integración/análisis backend; Alexis, UI/cliente HTTP y análisis frontend; Matías, estructura/operaciones DB/Prisma/entornos/CI/Cypress. No duplicar contratos, clientes, fixtures o suites.
- Controladores sin SQL/negocio, componentes sin persistencia directa. Parametrizar consultas, mapear errores, validar entradas y mantener secretos fuera del repositorio.
- Mantener una única cadena SQL, un schema Prisma y una fábrica por proceso. La interfaz reutiliza tokens/componentes con etiquetas, teclado y estados de carga/vacío/error/éxito.

## Repositorios y coordinación

**Backend y frontend son dos repositorios Git independientes.** Cada uno tiene su propio package.json, package-lock.json, configuración, variables de entorno, ramas/PR y pipeline. Los prefijos `backend/` y `frontend/` de esta guía indican la raíz de cada repositorio; no son subcarpetas de un repositorio común y los clones no tienen que estar juntos.

Backend conserva `database/`, Compose, Prisma y la API. Frontend configura `VITE_API_BASE_URL`; backend habilita CORS para el origen web acordado. No poner secretos DB en frontend ni importar archivos de otro clon.

Cristian mantiene el contrato HTTP en `backend/docs/contracts/openapi.yaml`; Alexis consume una copia versionada en `frontend/docs/contracts/openapi.yaml` y registra commit/hash en `version.json`. Cambios del contrato se coordinan con PR relacionados, sin un paquete compartido por ruta local.

Backend ejecuta análisis/integración/build; frontend ejecuta análisis/build/sistema Cypress contra un backend de revisión fija y DB aislada. Matías orquesta CI; Jhon configura análisis backend; Alexis configura análisis frontend con revisión de Jhon. CP-016 conserva dos reportes estáticos dentro del mismo caso.

La evidencia integrada identifica `backendCommit` y `frontendCommit` cuando corresponda, además de la revisión del contrato. No asumir un único commit común ni que el job tenga otro clon como directorio hermano.

## 3. Archivos bajo tu responsabilidad

`backend/src/modules/orders/**`, `backend/docs/contracts/openapi.yaml`; revisar o proponer cambios SQL a Matías; las operaciones de base de datos se realizan según el manual y solo cuando Matías las solicite expresamente.

## 4. Historias y subtareas

### HT-01 · Preparar el entorno de desarrollo

Como Developer, necesito API, web y persistencia configuradas para integrar el producto.

**Aceptación compartida:** Backend y frontend configurados en repositorios distintos, sin secretos; pipelines propios; integración por URL API y contrato versionado; un fallo reportado impide declarar la entrega aprobada.

- [ ] **S1-T06 · Cerrar contrato HTTP único, errores y puertos de pedido** (1 h; D1).
  - Depende de: Reglas mínimas del negocio; diseño común del contrato con Jhon/Alexis.
  - Entregar: Cristian integra el contrato HTTP canónico en backend/docs/contracts/openapi.yaml y puertos Orders; Jhon revisa Zones; Alexis consume una revisión/hash del contrato en frontend, sin importar código backend.

### HU-ZON-01 · Definir zonas

Como personal del negocio, quiero definir zonas de reparto para clasificar pedidos.

**Aceptación compartida:** Una zona válida se registra y está disponible para pedidos; un nombre vacío no crea zona. Se verifica con CP-003 y el recorrido CP-015.

- [ ] **S1-T11 · Revisar contratos de capas y compatibilidad dominio/SQL** (1 h; D2).
  - Depende de: S1-T07; S1-T09.
  - Entregar: Cristian revisa ZoneLookup, reglas y propuestas SQL; Matías gestiona las operaciones DB conforme al manual; Prisma no filtra tipos ni errores técnicos.

### HU-PED-01 · Registrar pedidos

Como personal del negocio, quiero registrar dirección, zona, fecha y hora deseadas de entrega.

**Aceptación compartida:** El pedido válido queda persistido como pendiente; rechazar datos mínimos ausentes/incorrectos o zona inexistente. Conservar fecha de creación separada de entrega y permitir pedidos para hoy. Verificar por CP-005/009/010 y CP-015.

- [ ] **S1-T12 · Crear dominio Pedido y caso RegisterOrder** (4 h; D1-D2).
  - Depende de: S1-T06; política de registro y puertos definidos.
  - Entregar: Implementar reglas, Clock y puertos puros; revisar código y preparar su conexión para verificarlo por integración; con regresiones autorizadas por la revisión posterior.

- [ ] **S1-T13 · Conectar casos de pedido con Prisma y Express** (4 h; D2-D3).
  - Depende de: S1-T12; S1-T06; integración requiere S1-T02 y S1-T07.
  - Entregar: Adapter recibe cliente único y usa SQL parametrizado autorizado; mappers/errores en bordes; no prisma CRUD directo con rol restringido.

### HU-PED-02 · Recuperar pedidos registrados

Como personal del negocio, quiero recuperar los pedidos para preparar el trabajo de reparto.

**Aceptación compartida:** Los datos guardados pueden consultarse desde web sin alterar registro ni entrega. Los filtros acordados son apoyo de consulta, no casos obligatorios separados.

- [ ] **S1-T17 · Implementar ListOrders/GetOrder y consulta Prisma encapsulada** (3 h; D3-D4).
  - Depende de: S1-T13.
  - Entregar: Cristian produce una sola consulta/mapper de pedido; GetOrder de T13 se reutiliza, no se implementa de nuevo; filtros AND por entrega.

### HP-01 · Comprobar integración

Como equipo, quiero comprobar API y persistencia reales con datos conocidos.

**Aceptación compartida:** Ejecutar CP-003/005/009/010 en una sola suite con entorno aislado; conservar resultados y defectos; no simular la base.

- [ ] **S1-T23 · Revisar adaptación Prisma y hallazgos de análisis** (1 h; D4-D5).
  - Depende de: S1-T21; S1-T22.
  - Entregar: Cristian verifica integridad/mappers/contratos y corrige hallazgos de sus módulos; no crea otra suite API/Sonar config.

### HT-02 · Revisar arquitectura y calidad

Como equipo, quiero mantener reglas de capas y SOLID durante el desarrollo.

**Aceptación compartida:** Revisión de código y análisis estático; corregir dependencias, responsabilidades y duplicaciones. No añadir pruebas aisladas ni un catálogo de arquitectura.

- [ ] **S1-T27 · Revisar núcleo, puertos y propiedad de contratos** (1 h; D4).
  - Depende de: S1-T06; S1-T12; S1-T13.
  - Entregar: Revisión de código de Domain/Application y mappers; confirmar independencia y propietario único, con regresiones autorizadas por la revisión posterior.

## 5. Orden y coordinación

D1: cerrar contrato con Jhon/Alexis y empezar dominio. D2–D3: conectar Express/Prisma usando el cliente de Matías; Jhon incorpora solicitudes reales a la suite existente. D3–D4: consulta y revisión de fechas. D5: corregir hallazgos y revisar evidencia. No crear otra suite API ni un segundo contrato.

## 6. Casos de prueba y participación

**Catálogo total:** 6 casos, no seis por integrante. Las variantes válidas/inválidas pertenecen al mismo caso.

### S1-CP-009 · Separación entre registro y entrega

**Tipo:** Integración. **Herramientas:** Jest + Supertest + PostgreSQL.

**Responsable/colaboración:** Jhon: automatización HTTP; Cristian: revisión de datos.

**Datos:** Pedido registrado hoy para una fecha de entrega posterior.

**Procedimiento:** Registrar el pedido; recuperar el registro y comparar fecha de creación con fecha/hora deseadas de entrega.

**Esperado:** Se conservan por separado el momento de registro y la entrega solicitada; no se sustituye una fecha por la otra.

Jhon automatiza las peticiones de CP-009 en la suite de integración; tú validas los datos y corriges el módulo.

**Registro:** No ejecutado / Aprobado / Fallido / Bloqueado; anotar commit, entorno, fecha, ejecutor, obtenido y evidencia/defecto.

## 7. Datos y reglas del incremento

| Operación | Entrada o salida que debes respetar |
|---|---|
| Crear zona | Entrada `{ "name": "Centro" }`; rechazar vacío/espacios. Respuesta con `id`, `name`, `createdAt`, `updatedAt`. |
| Registrar pedido | Entrada `zoneId`, `deliveryAddress`, `deliveryDate`, `deliveryTime`; zona existente y activa, dirección no vacía y fecha/hora válidas. |
| Pedido registrado | Devuelve los campos anteriores más `id`, `status: "pendiente"`, `createdAt`, `updatedAt`. El cliente no decide estado ni fecha de registro. |
| Listar pedidos | Filtros opcionales `deliveryDate` y `zoneId`; juntos usan AND. Filtrar por entrega, no por creación. Respuesta `{ "items": [...] }`; vacío válido no es error. |
| Consultar identidad | `GetOrder` se implementa una vez y se reutiliza en registro/consulta; distinguir ausencia de fallo técnico. |

- UUID como string, día de entrega `YYYY-MM-DD`, hora `HH:mm`, instantes de creación/actualización ISO-8601 UTC. Día de negocio: `America/Guayaquil`. No convertir el día/hora local a UTC para luego recortarlo.
- Rechazar campos/UUID/fechas inválidos con `VALIDATION_ERROR`, zona inexistente con `ZONE_NOT_FOUND`, conflicto con `DATA_CONFLICT` y fallo técnico con `PERSISTENCE_UNAVAILABLE`. Cristian cierra URLs, estados HTTP y formato de errores en T06; el resto consume ese contrato único.
- No imponer el rechazo de fechas pasadas como criterio del enunciado. Si una regla técnica del SQL lo exige, resolverla como decisión de implementación; las pruebas obligatorias cubren datos válidos y pedidos para hoy. No agregar campos obligatorios no solicitados.
- La persistencia genera los metadatos de creación; usar el día real de negocio al probar el pedido para hoy.
- Fixture de consulta: zonas Centro/Norte/Sur y 12 pedidos, dos por combinación de zona y fecha (20 y 26/10/2026). Esperados: 12 sin filtros, 6 por fecha, 4 por zona, 2 por fecha+zona y 0 sin coincidencias. Reajustar fechas/esperados juntos si cambia el calendario de prueba.
- Restaurar/aislar la fixture por ejecución. Nunca validar conteos sobre datos que otro test está modificando ni duplicar SQL de preparación entre suites.

## 8. Entrega y cierre

- Planning: 30 min; Daily: 10 min/día; Review: 25 min; Retrospective: 15 min. Total 2 h. Reserva de 3 h para defectos/imprevistos.
- Entregar PR revisado, reglas de capas/SOLID cumplidas y los casos asignados con evidencia real. No declarar Done con fallos críticos/altos o resultados obligatorios pendientes.
- Pipelines propios: backend tipos/estático/integración/build; frontend tipos/estático/build/Cypress contra backend de revisión fija. No añadir jobs, dependencias ni umbrales de cobertura de pruebas aisladas.

El equipo informa que estructura y base de datos ya están realizadas. Consume esas entregas; coordina con Matías cualquier bloqueo de integración. No inicialices otro proyecto ni repitas el despliegue.

## Validación técnica del 20/10/2026

Ver [cierre y trazabilidad de las 29 tareas](../../../revision-local/2026-10-20/CIERRE_TECNICO_SPRINT_01.md). Las responsabilidades de planificación se conservan; las correcciones y ejecuciones de esta revisión las realizó Codex por solicitud de Matías, sin atribuir reuniones o aprobaciones a los integrantes. Los checklists originales describen la entrega prevista y se interpretan junto al estado actualizado del backlog.
