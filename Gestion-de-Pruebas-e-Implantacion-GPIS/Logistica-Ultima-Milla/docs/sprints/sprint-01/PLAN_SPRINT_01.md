# Sprint 01 · Zonas y registro de pedidos

**Duración:** una semana (D1–D5); fecha de inicio a confirmar. **Capacidad:** 4 integrantes × (15 h de tareas + 2 h Scrum + 3 h de reserva). Estimación original: 60 h de tareas. El equipo informa 8 h de preparación de Matías ya realizadas; quedan 52 h planificadas pendientes: 7 h de Matías y 15 h por cada uno de los otros tres integrantes. Las siete semanas restantes del horizonte de dos meses se replanifican en la Review.

## 1. Objetivo

Definir zonas, registrar pedidos con dirección/fecha/hora de entrega y recuperar el registro desde web, con API y PostgreSQL reales. Rutas, repartidores, pedidos tardíos dentro de rutas y móvil se implementan después.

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

## Base previa informada como realizada

Arquitectura y base de datos ya se realizaron según el equipo. Se retiran del trabajo pendiente de Matías S1-T01 (2 h), S1-T02 (2 h), S1-T04 (1 h) y S1-T22 (3 h). No se repiten ni se contabilizan otra vez; esto no acredita resultados de las pruebas de aplicación. Matías usa esas entregas para integración, aceptación y evidencia.

## 3. Historias y tareas

### HT-01 · Integrar controles sobre la base ya preparada

Como Developer, necesito API, web y persistencia configuradas para integrar el producto.

**Aceptación:** Backend y frontend configurados en repositorios distintos, sin secretos; pipelines propios; integración por URL API y contrato versionado; un fallo reportado impide declarar la entrega aprobada.

| Tarea | Responsable | h | Días | Resultado |
|---|---|---:|---|---|
| S1-T03 · Orquestar GitHub Actions, SonarQube e integración | Matías Morales | 2 | D1-D2 | Dos pipelines: backend tipos/estático/integración/build y frontend tipos/estático/build/Cypress con backend de revisión fija; reportes con ambos commits |
| S1-T05 · Configurar Jest/Supertest de integración y ESLint/Sonar | Jhon Jumbo | 2 | D1 | Jest/Supertest e integración solo en backend/test/integration; ESLint/Sonar propios de backend; revisar configuración frontend de Alexis sin duplicarla |
| S1-T06 · Cerrar contrato HTTP único, errores y puertos de pedido | Cristian Ango | 1 | D1 | Cristian integra el contrato HTTP canónico en backend/docs/contracts/openapi.yaml y puertos Orders; Jhon revisa Zones; Alexis consume una revisión/hash del contrato en frontend, sin importar código backend |

### HU-ZON-01 · Definir zonas

Como personal del negocio, quiero definir zonas de reparto para clasificar pedidos.

**Aceptación:** Una zona válida se registra y está disponible para pedidos; un nombre vacío no crea zona. Se verifica con CP-003 y el recorrido CP-015.

| Tarea | Responsable | h | Días | Resultado |
|---|---|---:|---|---|
| S1-T07 · Implementar zonas backend limpias con Express y Prisma | Jhon Jumbo | 3 | D1-D2 | Jhon produce módulo Zones y sus puertos/casos/adapters/HTTP; reutiliza SQL create_zone; no regenera schema ni migraciones |
| S1-T08 · Comprobar zonas mediante integración API/base de datos | Jhon Jumbo | 2 | D2 | Implementar S1-CP-003 con alta/consulta y rechazo de nombre vacío en la misma suite de integración |
| S1-T09 · Crear UI de zonas React/Vite y base visual/HTTP compartida | Alexis López | 3 | D1-D2 | Alexis mantiene UI/cliente HTTP y configuración de análisis/build frontend; consumir copia versionada del contrato backend; Jhon revisa las reglas estáticas |
| S1-T10 · Verificar la pantalla de zonas en el sistema integrado | Alexis López | 1 | D2 | Alexis comprueba alta/selector con API real y entrega observaciones a Matías para S1-CP-015; no crea una suite de componentes |
| S1-T11 · Revisar contratos de capas y compatibilidad dominio/SQL | Cristian Ango | 1 | D2 | Cristian revisa ZoneLookup, reglas y propuestas SQL; Matías gestiona las operaciones DB conforme al manual; Prisma no filtra tipos ni errores técnicos |

### HU-PED-01 · Registrar pedidos

Como personal del negocio, quiero registrar dirección, zona, fecha y hora deseadas de entrega.

**Aceptación:** El pedido válido queda persistido como pendiente; rechazar datos mínimos ausentes/incorrectos o zona inexistente. Conservar fecha de creación separada de entrega y permitir pedidos para hoy. Verificar por CP-005/009/010 y CP-015.

| Tarea | Responsable | h | Días | Resultado |
|---|---|---:|---|---|
| S1-T12 · Crear dominio Pedido y caso RegisterOrder | Cristian Ango | 4 | D1-D2 | Implementar reglas, Clock y puertos puros; revisar código y preparar su conexión para verificarlo por integración; con regresiones autorizadas por la revisión posterior |
| S1-T13 · Conectar casos de pedido con Prisma y Express | Cristian Ango | 4 | D2-D3 | Adapter recibe cliente único y usa SQL parametrizado autorizado; mappers/errores en bordes; no prisma CRUD directo con rol restringido |
| S1-T14 · Crear formulario React con servicio y HttpOrderGateway | Alexis López | 4 | D2-D3 | Reutilizar UI/cliente HTTP de T09; solo contratos de borde; fechas/UUID correctos; Matías conecta composición global |
| S1-T15 · Verificar el registro desde el formulario integrado | Alexis López | 2 | D3-D4 | Revisar dirección, fecha y hora con web/API/DB reales dentro de S1-CP-015; corregir mensajes y colaborar en la suite única Cypress |
| S1-T16 · Integrar validaciones de pedido en la suite HTTP existente | Jhon Jumbo | 2 | D2-D3 | Añadir entradas incompletas o mal formadas al caso S1-CP-005; comprobar rechazo sin persistencia, sin crear otro caso |

### HU-PED-02 · Recuperar pedidos registrados

Como personal del negocio, quiero recuperar los pedidos para preparar el trabajo de reparto.

**Aceptación:** Los datos guardados pueden consultarse desde web sin alterar registro ni entrega. Los filtros acordados son apoyo de consulta, no casos obligatorios separados.

| Tarea | Responsable | h | Días | Resultado |
|---|---|---:|---|---|
| S1-T17 · Implementar ListOrders/GetOrder y consulta Prisma encapsulada | Cristian Ango | 3 | D3-D4 | Cristian produce una sola consulta/mapper de pedido; GetOrder de T13 se reutiliza, no se implementa de nuevo; filtros AND por entrega |
| S1-T18 · Crear listado/filtros React con servicios existentes | Alexis López | 2 | D3-D4 | Alexis reutiliza HttpOrderGateway, componentes y cliente HTTP; ninguna segunda implementación del contrato o de filtrado de negocio |
| S1-T19 · Verificar la consulta del pedido desde web | Alexis López | 1 | D4 | Comprobar que el registro se recupera con API real dentro de S1-CP-015; corregir interfaz, sin suite aislada ni otro E2E |
| S1-T20 · Comprobar fechas de pedido en integración | Jhon Jumbo | 2 | D3-D4 | Reutilizar la suite API/DB para S1-CP-009 y S1-CP-010; no usar adaptadores falsos ni crear una suite contractual separada |

### HP-01 · Comprobar integración

Como equipo, quiero comprobar API y persistencia reales con datos conocidos.

**Aceptación:** Ejecutar CP-003/005/009/010 en una sola suite con entorno aislado; conservar resultados y defectos; no simular la base.

| Tarea | Responsable | h | Días | Resultado |
|---|---|---:|---|---|
| S1-T21 · Integrar API/DB con Jest y Supertest | Jhon Jumbo | 3 | D2-D4 | Suite única API/DB con Jest/Supertest, Prisma y PostgreSQL reales; consumir fixtures de Matías; ejecutar CP-003/005/009/010 |
| S1-T23 · Revisar adaptación Prisma y hallazgos de análisis | Cristian Ango | 1 | D4-D5 | Cristian verifica integridad/mappers/contratos y corrige hallazgos de sus módulos; no crea otra suite API/Sonar config |

### HP-02 · Comprobar sistema y reunir evidencia

Como equipo, quiero evaluar el flujo web completo y reunir sus resultados.

**Aceptación:** Ejecutar CP-015 contra web/API/DB reales y consolidar con CP-016 y los cuatro casos de integración, todos del mismo commit.

| Tarea | Responsable | h | Días | Resultado |
|---|---|---:|---|---|
| S1-T24 · Automatizar flujo E2E web único con Cypress | Matías Morales | 2 | D3-D4 | Suite única frontend/cypress con API/DB reales de backend identificado; registrar ambos commits y revisión del contrato; sin ruta local obligatoria al otro clon |
| S1-T25 · Consolidar evidencias del Sprint | Matías Morales | 2 | D4-D5 | 6 casos con resultados y defectos; identificar backendCommit y frontendCommit cuando aplique; CP-016 conserva un reporte estático por repositorio |
| S1-T26 · Revisar frontend SOLID, diseño común y duplicación | Alexis López | 2 | D4-D5 | Revisar código y corregir hallazgos; validar interfaz con sistema real y Cypress de Matías, sin suites de componentes |

### HT-02 · Revisar arquitectura y calidad

Como equipo, quiero mantener reglas de capas y SOLID durante el desarrollo.

**Aceptación:** Revisión de código y análisis estático; corregir dependencias, responsabilidades y duplicaciones. No añadir pruebas aisladas ni un catálogo de arquitectura.

| Tarea | Responsable | h | Días | Resultado |
|---|---|---:|---|---|
| S1-T27 · Revisar núcleo, puertos y propiedad de contratos | Cristian Ango | 1 | D4 | Revisión de código de Domain/Application y mappers; confirmar independencia y propietario único, con regresiones autorizadas por la revisión posterior |
| S1-T28 · Revisar SOLID y duplicaciones con análisis estático | Jhon Jumbo | 1 | D4 | Revisión humana y reportes ESLint/Sonar; corregir hallazgos; sin suite contractual de sustitución |
| S1-T29 · Revisar criterios generales de aceptación del incremento | Matías Morales | 1 | D4 | Checklist de aceptación funcional/integración/arquitectura/calidad con evidencia, responsable y bloqueos; reutilizar los 6 casos, sin añadir tests ni rehacer áreas concluidas |

## 4. Pruebas del Sprint

| Caso | Objetivo | Tipo | Responsable |
|---|---|---|---|
| S1-CP-003 | Zonas: registro y validación integrada | Integración | Jhon Jumbo |
| S1-CP-005 | Pedidos: registro y validación integrada | Integración | Jhon Jumbo |
| S1-CP-009 | Separación entre registro y entrega | Integración | Cristian Ango |
| S1-CP-010 | Recepción de pedidos para hoy | Integración | Jhon Jumbo |
| S1-CP-015 | Registro desde la aplicación web | Sistema | Matías Morales |
| S1-CP-016 | Análisis estático y correcciones | Análisis estático | Jhon Jumbo |

**Total: 6 casos: 4 de integración, 1 de sistema y 1 de análisis estático.** Las entradas válidas/incorrectas se ejecutan como variantes del mismo caso y no se contabilizan como casos nuevos. Los IDs 004 y 006 se retiran; sus validaciones se incorporan a CP-003 y CP-005 mediante API/DB reales.

El CSV contiene datos, pasos, esperado, herramientas y autoría. Las guías individuales incluyen su participación sin duplicar las suites. Estado actualizado en el CSV: seis casos aprobados localmente con evidencia; esto no acredita CI remoto ni Review.

## 5. Entorno y herramientas

- Jest ejecuta únicamente integración con Supertest, Express/Prisma y PostgreSQL reales. No se elimina Jest, porque aquí su uso es integración, no pruebas aisladas.
- Cypress comprueba el sistema web/API/DB completo. Alexis valida y corrige UI sobre ese sistema y colabora con la única suite de Matías.
- ESLint/SonarQube realizan análisis estático; GitHub Actions integra análisis, integración, build y sistema. No instalar/configurar Vitest, React Testing Library ni suites de puertos falsos para este plan.
- Matías entrega configuración backend, Prisma y una única fuente de fixtures/reset. Bases de test aisladas; no usar ni borrar desarrollo/demo. Las instrucciones de persistencia se encuentran exclusivamente en su manual.
- Usar datos sintéticos conocidos; para entrega hoy y futura calcular fechas relativas al día real en America/Guayaquil. Conservar fecha de creación del servidor por separado.
- Los 12 pedidos de la fixture funcional no acreditan volumen, carga ni estrés. Estas campañas necesitarán cantidades significativas de pedidos/repartidores/zonas/rutas y un informe de datos, condiciones, resultados y mejoras.

## 6. Coordinación y cierre

D1: recibir estructura/persistencia ya realizadas, acordar contrato y completar CI. D2: zonas y comienzo de integración. D3: registro desde web. D4: consulta, integración y Cypress. D5: correcciones, reportes y Review. Revisores: Cristian/Jhon para API, Alexis/Matías para web y entorno.

Eventos por persona: Planning 30 min; Daily 10 min/día; Review 25 min; Retrospective 15 min. Total 2 h.

Done requiere entrega funcional, revisión de capas/SOLID/duplicación y resultados aprobados de los seis casos aplicables. Guardar commit, entorno, ejecutor, esperado/obtenido, evidencias y defectos. No afirmar cumplimiento de la exigencia de unitarias del Word mientras estén excluidas. No inventar cobertura o resultados.

## Revisión general de aceptación

Matías coordina el checklist funcional, de integración, arquitectura/calidad y evidencia de su guía. Cristian, Jhon y Alexis revisan y corrigen sus áreas. El checklist reutiliza los seis casos y la revisión de PR; no añade pruebas ni sustituye la aceptación de negocio.

## Validación técnica del 20/10/2026

Ver [cierre y trazabilidad de las 29 tareas](../../revision-local/2026-10-20/CIERRE_TECNICO_SPRINT_01.md). Las responsabilidades de planificación se conservan; las correcciones y ejecuciones de esta revisión las realizó Codex por solicitud de Matías, sin atribuir reuniones o aprobaciones a los integrantes. Los checklists originales describen la entrega prevista y se interpretan junto al estado actualizado del backlog.
