# Sprint 01 · Matías Morales · Integración y aceptación

## 1. Objetivo y trabajo pendiente

Integrar las entregas de backend y frontend, comprobar los criterios generales del incremento, ejecutar el recorrido de sistema y consolidar las evidencias de prueba.

**Trabajo pendiente estimado: 7 h.** Se mantienen 2 h de eventos Scrum y 3 h de reserva. De las 15 h de tareas originales, 8 h corresponden a preparaciones que el equipo informa como realizadas; no se vuelven a planificar ni a contabilizar como pendientes. No es necesario llenar esas 8 h con tareas nuevas.

**Estado de las pruebas:** seis casos aprobados localmente con resultados conservados. La ejecución remota de CI y la aceptación de negocio siguen pendientes; no se declara cerrado todo el Sprint.

## 2. Base de trabajo ya realizada

| Tarea anterior | Entrega recibida | Estimación original |
|---|---|---:|
| S1-T01 | Preparación inicial y estructura de los repositorios backend y frontend | 2 h |
| S1-T02 | Preparación de PostgreSQL, esquema y configuración Prisma | 2 h |
| S1-T04 | Documentación de aplicaciones, versiones y procedimientos de arranque | 1 h |
| S1-T22 | Fixtures y ciclo de vida del ambiente de base de datos de pruebas | 3 h |

Se registran como **realizadas según el equipo**. Este MD no vuelve a instruir su construcción. Si falta un recurso al integrar, registrar el bloqueo y coordinar su corrección en el área correspondiente; no regenerar proyectos, migraciones ni configuración como parte de la revisión.

## 3. Reglas generales y límites

- Backend y frontend son repositorios Git independientes, cada uno con su configuración, lockfile, ramas, PR y pipeline. No importar archivos entre clones ni exigir que estén en carpetas hermanas.
- Backend conserva API, PostgreSQL, Prisma, migraciones y fixtures. Frontend conserva React y Cypress y configura `VITE_API_BASE_URL`; backend habilita el origen CORS acordado. No exponer secretos DB en frontend.
- Cristian mantiene el contrato HTTP canónico; Alexis consume una copia identificada por revisión/hash. Cada evidencia integrada registra `backendCommit`, `frontendCommit` cuando aplique, contrato y datos utilizados.
- Clean Architecture: Domain/Application sin frameworks, ORM, SQL ni IO; adaptadores y mappers en Infrastructure; HTTP/UI en Presentation; dependencias construidas en Bootstrap. Revisar ciclos y responsabilidades SOLID sin crear suites adicionales.
- Cristian corrige pedidos/contrato; Jhon corrige zonas e integración/análisis backend; Alexis corrige frontend y su análisis. Matías coordina integración, CI, Cypress y evidencia; no asume la implementación de sus módulos.
- La solicitud directa posterior autoriza regresiones unitarias/HTTP/DOM; sustituye la exclusión original. Se conservan seis casos de aceptación. Carga y estrés corresponden al producto completo.
- Las operaciones que cambien servicios o datos requieren solicitud explícita para ese entorno. Este MD no contiene comandos de despliegue ni autoriza recrear o borrar recursos.

## 4. Historias y subtareas pendientes

### HT-01 · Integrar los controles de ambos repositorios

Como equipo, queremos ejecutar los controles sobre las aplicaciones ya preparadas para obtener resultados repetibles y detectar fallos antes de entregar.

- [ ] **S1-T03 · Orquestar GitHub Actions, SonarQube e integración** (2 h; D1–D2).
  - Recibir la configuración de análisis/integración backend de Jhon y la de análisis/build frontend de Alexis.
  - Integrar los pipelines existentes o completar solo lo que falte: backend tipos/estático/integración/build; frontend tipos/estático/build/Cypress.
  - Configurar la ejecución de Cypress contra una revisión fija de backend y el ambiente de pruebas ya preparado. No duplicar fixtures ni usar producción.
  - Entregar resultados/reportes por repositorio, con sus commits; registrar servicios o permisos ausentes como bloqueo. No añadir suites aisladas ni cobertura ficticia.

### HP-02 · Comprobar el sistema y consolidar evidencia

Como equipo, queremos verificar que las partes entregadas funcionan juntas y presentar resultados trazables de las pruebas del Sprint.

- [x] **S1-T24 · Automatizar flujo E2E web único con Cypress** (2 h; D3–D4).
  - Depende de las pantallas integradas de Alexis, endpoints de Cristian/Jhon y el ambiente recibido.
  - Mantener una sola suite en `frontend/cypress/`, ruta relativa al repositorio frontend.
  - Ejecutar CP-015 con web, API y PostgreSQL reales: crear zona, registrar pedido, recuperar el registro y comprobar persistencia.
  - Entregar reporte con el par de commits, contrato, datos, esperado/obtenido y defectos. Alexis apoya el diagnóstico y corrige la interfaz.

- [x] **S1-T25 · Consolidar evidencias del Sprint** (2 h; D4–D5).
  - Recibir de Jhon los cuatro casos de integración y el análisis backend; de Alexis, el análisis frontend; incorporar el resultado propio de CP-015.
  - Reunir los seis casos en un reporte de cierre con estado, evidencia y defectos. CP-016 contiene dos reportes estáticos dentro del mismo caso.
  - Registrar corrección, autor responsable y reejecución afectada. Un fallo/bloqueo se conserva como tal; no sustituirlo por una aprobación general.
  - Entregar el par de revisiones candidato para Review y la lista de criterios cumplidos o pendientes.

### HT-02 · Revisar aceptación del incremento

Como equipo, queremos comprobar el cumplimiento del trabajo entregado antes de presentar el Sprint.

- [ ] **S1-T29 · Revisar criterios generales de aceptación del incremento** (1 h; D4–D5).
  - Revisar las entregas con Cristian, Jhon y Alexis usando el checklist de la sección siguiente.
  - Vincular cada criterio a una entrega, revisión o caso existente. No crear un test adicional por cada checkbox.
  - Registrar criterio, resultado, evidencia, defecto/bloqueo y responsable. Cada autor corrige sus archivos; Matías verifica la integración y el estado final.

## 5. Criterios generales de aceptación del Sprint 1

Estos criterios evalúan zonas, registro y recuperación de pedidos. No son la aceptación final de rutas, repartidores ni móvil, y no aumentan el número de pruebas.

- [x] **Entregas identificadas:** backend y frontend tienen revisiones compatibles; contrato consumido y configuración de comunicación identificados, sin imports entre repositorios.
- [x] **Zonas:** una zona válida se guarda y puede utilizarse en un pedido; nombre vacío rechazado (CP-003 y recorrido CP-015).
- [x] **Pedidos:** dirección, fecha, hora y zona válidas se conservan; entradas obligatorias ausentes/incorrectas o zona inexistente se rechazan sin guardar un pedido (CP-005).
- [x] **Fechas:** registro y entrega se conservan separados, y se aceptan pedidos para hoy (CP-009 y CP-010).
- [x] **Sistema web:** se completa el recorrido de registro desde la interfaz y los datos se recuperan del backend real (CP-015).
- [x] **Calidad del código:** existen análisis y correcciones backend/frontend; revisar capas, SOLID, mappers y duplicaciones sobre los PR de cada autor (CP-016 y revisión de código).
- [x] **Pruebas y evidencias:** los seis casos tienen estado y evidencia reales del par de revisiones evaluado; no hay resultados ficticios ni casos extra de arquitectura o pruebas aisladas.
- [ ] **Defectos y cierre:** ningún fallo crítico/alto del incremento queda abierto al declararlo terminado. Los bloqueos tienen dueño y acción; lo pendiente se informa en Review.

## 6. Casos y responsables de la evidencia

| Caso | Tipo | Qué se comprueba | Producción de evidencia |
|---|---|---|---|
| CP-003 | Integración | Registro y validación de zonas | Jhon |
| CP-005 | Integración | Registro y validación de pedidos | Jhon; Cristian corrige Orders |
| CP-009 | Integración | Separación de registro y entrega | Jhon automatiza; Cristian revisa datos |
| CP-010 | Integración | Recepción de pedidos para hoy | Jhon |
| CP-015 | Sistema | Registro desde web y recuperación persistente | Matías; Alexis apoya UI |
| CP-016 | Análisis estático | Hallazgos y correcciones de ambos repositorios | Jhon backend; Alexis frontend; cada autor corrige |

**Total: 6 casos: 4 de integración, 1 de sistema y 1 de análisis estático.** Las variantes válidas/incorrectas pertenecen al mismo caso. Matías consolida los resultados, no genera otra suite de integración o de análisis.

## 7. Secuencia y entrega final

- **D1–D2:** recibir entregas ya preparadas, acordar revisiones compatibles y completar CI sin recrear infraestructura.
- **D3–D4:** ejecutar el recorrido de sistema cuando estén disponibles los módulos y pantallas; revisar criterios de aceptación con los autores.
- **D4–D5:** registrar defectos, recibir correcciones y sus resultados; consolidar el reporte y preparar Review.

Planning 30 min; Daily 10 min/día; Review 25 min; Retrospective 15 min: 2 h. La reserva de 3 h cubre imprevistos y regresiones; no implica nuevas funcionalidades.

Entregar: configuración CI que falte, suite/reporte Cypress, checklist de aceptación y reporte de los seis casos con el par de commits, evidencias, defectos y pendientes. La revisión técnica es compartida; la aceptación de negocio se acuerda en Review con quien representa al producto.

## Validación técnica del 20/10/2026

Ver [cierre y trazabilidad de las 29 tareas](../../../revision-local/2026-10-20/CIERRE_TECNICO_SPRINT_01.md). Las responsabilidades de planificación se conservan; las correcciones y ejecuciones de esta revisión las realizó Codex por solicitud de Matías, sin atribuir reuniones o aprobaciones a los integrantes. Los checklists originales describen la entrega prevista y se interpretan junto al estado actualizado del backlog.

S1-T03 está implementada en código, pero bloqueada en ejecución remota por startup_failure de Actions y secretos externos; main y los PR ya están publicados. S1-T29 tiene validación técnica; permanece abierto el cierre formal con el equipo. Los criterios marcados acreditan ejecución/revisión técnica local, no aprobación humana de PR.
