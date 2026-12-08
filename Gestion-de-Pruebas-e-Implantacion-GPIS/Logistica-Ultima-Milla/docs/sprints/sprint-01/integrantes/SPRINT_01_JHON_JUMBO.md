# Sprint 01 · Jhon Jumbo

**Duración:** D1–D5. **Capacidad:** 15 h de tareas + 2 h de eventos + 3 h de reserva. **Estado actualizado:** entregas técnicas verificadas localmente; CI remoto y Review pendientes. Véase el reporte de cierre.

## 1. Resultado que debes entregar

Implementar zonas y la suite única de integración API/DB; configurar y revisar análisis estático.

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

`backend/src/modules/zones/**`, `backend/test/integration/**`, configuración Jest/Supertest y ESLint/Sonar del repositorio backend.

## 4. Historias y subtareas

### HT-01 · Preparar el entorno de desarrollo

Como Developer, necesito API, web y persistencia configuradas para integrar el producto.

**Aceptación compartida:** Backend y frontend configurados en repositorios distintos, sin secretos; pipelines propios; integración por URL API y contrato versionado; un fallo reportado impide declarar la entrega aprobada.

- [ ] **S1-T05 · Configurar Jest/Supertest de integración y ESLint/Sonar** (2 h; D1).
  - Depende de: S1-T01.
  - Entregar: Jest/Supertest e integración solo en backend/test/integration; ESLint/Sonar propios de backend; revisar configuración frontend de Alexis sin duplicarla.

### HU-ZON-01 · Definir zonas

Como personal del negocio, quiero definir zonas de reparto para clasificar pedidos.

**Aceptación compartida:** Una zona válida se registra y está disponible para pedidos; un nombre vacío no crea zona. Se verifica con CP-003 y el recorrido CP-015.

- [ ] **S1-T07 · Implementar zonas backend limpias con Express y Prisma** (3 h; D1-D2).
  - Depende de: S1-T06; adaptador/integración requieren S1-T02.
  - Entregar: Jhon produce módulo Zones y sus puertos/casos/adapters/HTTP; reutiliza SQL create_zone; no regenera schema ni migraciones.

- [ ] **S1-T08 · Comprobar zonas mediante integración API/base de datos** (2 h; D2).
  - Depende de: S1-T07.
  - Entregar: Implementar S1-CP-003 con alta/consulta y rechazo de nombre vacío en la misma suite de integración.

### HU-PED-01 · Registrar pedidos

Como personal del negocio, quiero registrar dirección, zona, fecha y hora deseadas de entrega.

**Aceptación compartida:** El pedido válido queda persistido como pendiente; rechazar datos mínimos ausentes/incorrectos o zona inexistente. Conservar fecha de creación separada de entrega y permitir pedidos para hoy. Verificar por CP-005/009/010 y CP-015.

- [ ] **S1-T16 · Integrar validaciones de pedido en la suite HTTP existente** (2 h; D2-D3).
  - Depende de: S1-T12; S1-T13.
  - Entregar: Añadir entradas incompletas o mal formadas al caso S1-CP-005; comprobar rechazo sin persistencia, sin crear otro caso.

### HU-PED-02 · Recuperar pedidos registrados

Como personal del negocio, quiero recuperar los pedidos para preparar el trabajo de reparto.

**Aceptación compartida:** Los datos guardados pueden consultarse desde web sin alterar registro ni entrega. Los filtros acordados son apoyo de consulta, no casos obligatorios separados.

- [ ] **S1-T20 · Comprobar fechas de pedido en integración** (2 h; D3-D4).
  - Depende de: S1-T17.
  - Entregar: Reutilizar la suite API/DB para S1-CP-009 y S1-CP-010; no usar adaptadores falsos ni crear una suite contractual separada.

### HP-01 · Comprobar integración

Como equipo, quiero comprobar API y persistencia reales con datos conocidos.

**Aceptación compartida:** Ejecutar CP-003/005/009/010 en una sola suite con entorno aislado; conservar resultados y defectos; no simular la base.

- [ ] **S1-T21 · Integrar API/DB con Jest y Supertest** (3 h; D2-D4).
  - Depende de: S1-T02; S1-T07; S1-T13/S1-T17; acordar harness/fixtures con S1-T22.
  - Entregar: Suite única API/DB con Jest/Supertest, Prisma y PostgreSQL reales; consumir fixtures de Matías; ejecutar CP-003/005/009/010.

### HT-02 · Revisar arquitectura y calidad

Como equipo, quiero mantener reglas de capas y SOLID durante el desarrollo.

**Aceptación compartida:** Revisión de código y análisis estático; corregir dependencias, responsabilidades y duplicaciones. No añadir pruebas aisladas ni un catálogo de arquitectura.

- [ ] **S1-T28 · Revisar SOLID y duplicaciones con análisis estático** (1 h; D4).
  - Depende de: S1-T06; S1-T08; S1-T20; resultados de S1-T21.
  - Entregar: Revisión humana y reportes ESLint/Sonar; corregir hallazgos; sin suite contractual de sustitución.

## 5. Orden y coordinación

D1: configurar integración y análisis; acordar contrato con Cristian. D2: terminar zonas y CP-003. D2–D4: ampliar la misma suite con CP-005/009/010 usando fixtures de Matías. D4–D5: revisar estático CP-016 y corregir/regresar. No crear mocks como sustituto de API/DB real.

## 6. Casos de prueba y participación

**Catálogo total:** 6 casos, no seis por integrante. Las variantes válidas/inválidas pertenecen al mismo caso.

### S1-CP-003 · Zonas: registro y validación integrada

**Tipo:** Integración. **Herramientas:** Jest + Supertest + PostgreSQL.

**Responsable/colaboración:** Jhon: integración.

**Datos:** Zona con nombre válido y variante de nombre vacío.

**Procedimiento:** Registrar y consultar zona válida mediante API; comprobar disponibilidad para pedidos; enviar nombre vacío.

**Esperado:** La zona válida se conserva y puede usarse en pedidos; el nombre vacío se rechaza sin crear zona.

### S1-CP-005 · Pedidos: registro y validación integrada

**Tipo:** Integración. **Herramientas:** Jest + Supertest + PostgreSQL.

**Responsable/colaboración:** Jhon: integración; Cristian: implementación Orders.

**Datos:** Pedido completo con zona definida; variantes con dirección, fecha u hora ausentes o inválidas; zona inexistente.

**Procedimiento:** Registrar y recuperar un pedido por API; enviar variantes inválidas; comprobar respuestas y datos guardados.

**Esperado:** El pedido válido conserva dirección, fecha, hora y zona; los datos incompletos o inválidos y la zona inexistente se rechazan sin guardar pedido.

### S1-CP-010 · Recepción de pedidos para hoy

**Tipo:** Integración. **Herramientas:** Jest + Supertest + PostgreSQL.

**Responsable/colaboración:** Jhon: integración.

**Datos:** Pedido con entrega para el día actual y zona válida.

**Procedimiento:** Registrar el pedido por API y recuperar sus datos.

**Esperado:** El pedido se registra para hoy; la inserción en rutas se probará cuando se implemente el módulo de rutas.

### S1-CP-016 · Análisis estático y correcciones

**Tipo:** Análisis estático. **Herramientas:** ESLint + SonarQube.

**Responsable/colaboración:** Jhon: análisis backend; Alexis: análisis frontend; Matías: CI de ambos; cada autor corrige sus archivos.

**Datos:** Código API y web del Sprint.

**Procedimiento:** Ejecutar análisis estático en cada repositorio; revisar y corregir hallazgos; conservar los dos reportes con su commit respectivo.

**Esperado:** Dos resultados estáticos del mismo incremento, cada uno con su commit y correcciones; ambos se registran dentro de este único caso.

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
