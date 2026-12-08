# Plan de desarrollo Scrum del sistema de logística

**Repositorios:** backend y frontend son independientes, con configuración, lockfile y CI propios. Persistencia y API pertenecen a backend; frontend consume HTTP y una revisión del contrato, sin imports entre clones.

> **Pruebas vigentes:** no se realizan pruebas unitarias por instrucción del equipo, aunque figuran en el Word. Sprint 1: 6 casos de integración/sistema/estático. Para los siguientes incrementos se mantienen volumen, carga y estrés, además de integración/sistema/estático; los catálogos históricos quedan sustituidos.



> **Actualización 14/10/2026:** Clean Architecture y SOLID son obligatorios en todo el producto. El reparto vigente del primer Sprint es la [versión 2 semanal](sprint-01/PLAN_SPRINT_01.md), con [reglas arquitectónicas](../arquitectura/ARQUITECTURA_REPOSITORIO.md) y cuatro guías individuales actualizadas. El esquema Docker/PostgreSQL completo existe como archivos preparados; las aplicaciones se construyen por incrementos. El calendario original de cuatro Sprints de dos semanas es antecedente: tras reducir Sprint 1 a una semana, la distribución de las siete semanas restantes sigue pendiente de replanificación.

## Propósito y alcance

Este plan organiza el desarrollo de un MVP funcional de logística de última milla en ocho semanas, en cuatro Sprints de dos semanas. El equipo tendrá cuatro Developers. La planificación se basa en el enunciado `Enunciado_Proyecto_Sistema_Logistica.docx` y asume un producto nuevo: en la carpeta de trabajo solo está el documento, sin código ni configuración previa.


La arquitectura propuesta para este plazo es un backend modular con una API compartida por la web y el móvil, y una base de datos transaccional. La separación inicial será por módulos —pedidos y zonas, planificación de rutas, repartidores y seguimiento—, sin asumir microservicios. El stack concreto queda fijado por el informe proporcionado; los Developers ajustan versiones y configuración compatibles durante D1.

## Meta del producto y criterios de éxito

**Product Goal:** permitir que un negocio organice las entregas de un día de alta demanda con datos consistentes, rutas dentro de capacidad y seguimiento del estado desde el móvil.

Al cierre de la octava semana, el incremento se considera aceptable cuando:

1. El personal puede crear y consultar pedidos y zonas desde la web.
2. Los pedidos pendientes se agrupan por fecha y zona, y las rutas respetan una capacidad acordada.
3. Una ruta solo se asigna a un repartidor elegible; los conflictos de asignación simultánea no producen duplicados ni sobrecapacidad.
4. El sistema aplica una política definida para pedidos tardíos: insertar en ruta compatible, crear una ruta nueva o dejar el pedido pendiente.
5. El repartidor puede consultar la ruta y actualizar los estados permitidos desde el móvil.
6. La web refleja los cambios del móvil dentro del umbral de sincronización acordado.
7. Los flujos críticos tienen pruebas automatizadas y pasan en CI; volumen, carga y estrés se ejecutan en un ambiente aislado con datos sintéticos.
8. Se entregan código fuente, instrucciones para ejecutar el sistema, diseño de módulos y algoritmo, y reportes de pruebas.

Los umbrales cuantitativos de carga, sincronización y tiempo de respuesta se deben acordar durante el Sprint 1. El enunciado menciona cientos o miles de pedidos como contexto, pero no fija un volumen exacto ni SLA.

## Equipo y responsabilidades

En Scrum, Product Owner, Scrum Master y Developers son responsabilidades diferenciadas dentro de un solo Scrum Team. En este plan, yo preparo y mantengo el backlog, los criterios de aceptación y la facilitación Scrum. La persona usuaria representa la autoridad de negocio para confirmar prioridad y reglas. Los cuatro Developers deciden cómo realizar el trabajo y cuánto pueden tomar en cada Sprint.

Las asignaciones de abajo son responsables principales para facilitar coordinación; no crean silos. Todo Developer revisa cambios y contribuye a pruebas.

| Persona | Responsabilidad principal | Responsabilidades compartidas |
|---|---|---|
| Developer 2 | Algoritmo de armado de rutas, capacidad, asignación de repartidores y concurrencia. | Pruebas de invariantes, rendimiento, decisiones técnicas y revisiones. |
| Developer 3 | Aplicación web para personal: pedidos, zonas, rutas, ajustes manuales y estados. | Pruebas de componentes, accesibilidad básica, integración web/API y revisiones. |
| Developer 4 | Aplicación móvil para repartidores: consulta de ruta, paradas y actualización de estados. | Pruebas móviles, automatización de flujos críticos, sincronización y revisiones. |

En cada Sprint, los cuatro Developers planifican el trabajo juntos. En historias verticales, al menos dos Developers colaboran entre interfaz, API y pruebas para que el incremento funcione de extremo a extremo.

## Cadencia Scrum

- **Sprints:** cuatro Sprints fijos de dos semanas, para un total de ocho semanas.
- **Sprint Planning:** al inicio de cada Sprint, se acuerdan el Sprint Goal y el trabajo que el equipo considera viable.
- **Daily Scrum:** reunión diaria de hasta 15 minutos para inspeccionar el avance hacia el Sprint Goal y adaptar el plan.
- **Refinamiento del Product Backlog:** sesiones breves continuas; se aclaran reglas y criterios antes de que una historia entre a Sprint Planning.
- **Sprint Review:** al final de cada Sprint se demuestra software ejecutable a usuarios o interesados y se actualiza el Product Backlog con su feedback.
- **Sprint Retrospective:** después de la Review, el equipo acuerda una mejora concreta para el siguiente Sprint.
- **Punto de control semanal:** el Product Owner y los Developers revisan riesgos, alcance y dependencias; no sustituye los eventos Scrum.

## Product Backlog inicial

Orden recomendado por valor y dependencia. Las historias son candidatos; los Developers estiman y seleccionan el Sprint Backlog en cada Planning.

| Prioridad | Historia / resultado | Criterio de aceptación principal |
|---|---|---|
| P0 | Base ejecutable, acceso y ambiente de desarrollo | Los cuatro Developers pueden levantar la solución siguiendo el README; cada PR ejecuta CI. |
| P0 | Gestión de zonas | El personal crea, edita y consulta zonas; se define qué ocurre con direcciones fuera de zona. |
| P0 | Registro y consulta de pedidos | Se guarda fecha de registro separada de fecha/hora deseada de entrega; el pedido inicia en un estado acordado. |
| P0 | Generación de rutas | Pedidos pendientes se agrupan según fecha y zona y se respetan límites de capacidad. La operación es segura ante reintentos. |
| P0 | Asignación de rutas a repartidores | Solo se asigna a repartidores elegibles; un mismo pedido no queda en dos rutas activas y no hay rutas solapadas para el mismo repartidor. |
| P0 | Pedido de último momento | Se aplica la política acordada de inserción, nueva ruta o espera; no se rompen capacidad ni reglas de asignación. |
| P0 | Vista de ruta móvil | El repartidor autenticado ve sus rutas y paradas en el orden establecido. |
| P0 | Seguimiento y sincronización | Los cambios permitidos de estado se guardan y aparecen en web dentro del umbral acordado. |
| P1 | Ajuste manual desde web | Un usuario autorizado puede mover o reasignar pedidos sin romper invariantes; los cambios se reflejan en móvil. |
| P1 | Manejo de errores y recuperación | Fallos de red, reintentos y respuestas inválidas se presentan sin duplicar entregas ni perder estados confirmados. |
| P1 | Datos de demostración y reportes de prueba | Se pueden poblar entornos con datos sintéticos repetibles y emitir resultados de volumen, carga y estrés. |
| P2 / opcional | Seguimiento para cliente | Solo se incluye si los P0 están terminados y queda capacidad; el enunciado lo presenta como opcional. |

## Plan de ocho semanas

### Sprint 1 — Fundamentos y primer flujo ejecutable (semanas 1–2)

**Sprint Goal:** tener una base que todo el equipo pueda ejecutar y un primer flujo web/API para zonas y pedidos.

| Developer | Foco principal |
|---|---|
| 1 | Decisión de stack con el equipo, modelo inicial de pedidos y zonas, persistencia, endpoints y datos de prueba. |
| 2 | Prototipo de reglas de agrupación/capacidad; documentar opciones de heurística y riesgos de concurrencia. |
| 3 | Esqueleto web, flujo para crear/listar zonas y pedidos, estados de carga y error. |
| 4 | Decidir y preparar la base de la app móvil según capacidades del equipo; validar conexión a API y estrategia de pruebas móviles. |

**Entregable del Sprint:** aplicación ejecutable localmente, CI básico, migración inicial, contrato API acordado y flujo mínimo de crear y consultar pedidos y zonas. Criterios de Ready/Done definidos.

**Decisiones obligatorias al cierre:** tecnología web/móvil/backend; base de datos; autenticación y roles mínimos; capacidad de ruta; estados del pedido; geocodificación o asignación manual de zona; objetivo inicial de volumen y sincronización.

### Sprint 2 — Armado y asignación de rutas (semanas 3–4)

**Sprint Goal:** convertir pedidos pendientes en rutas válidas y asignables sin violar reglas de capacidad ni disponibilidad.

| Developer | Foco principal |
|---|---|
| 1 | Persistencia transaccional de rutas y paradas; endpoints de planificación y asignación. |
| 2 | Implementar la heurística acordada; asegurar agrupación, capacidad, idempotencia y asignación concurrente. |
| 3 | Vistas web de rutas, filtros por fecha/zona, repartidores disponibles y errores de planificación. |
| 4 | Preparar integración móvil para consultar una ruta asignada; apoyar automatización API y escenarios concurrentes. |

**Entregable del Sprint:** el personal genera rutas desde pedidos existentes, visualiza el resultado y asigna rutas a repartidores disponibles.

**Pruebas críticas:** ruta con capacidad exacta y capacidad excedida; zona/fecha mezcladas; pedido duplicado; dos solicitudes simultáneas compitiendo por un espacio; dos rutas simultáneas para un repartidor; repetición de la generación.

### Sprint 3 — Operación móvil, entrega y pedidos tardíos (semanas 5–6)

**Sprint Goal:** completar el flujo operativo desde la ruta asignada hasta la entrega y gestionar cambios durante el día.

| Developer | Foco principal |
|---|---|
| 1 | API de estados, historial de eventos, autorización y persistencia de cambios. |
| 2 | Política de pedidos tardíos, inserción/replanificación segura y conservación de invariantes. |
| 3 | Ajustes manuales en web y actualización visible del estado de cada pedido. |
| 4 | Vista de ruta y paradas en móvil, cambio de estado, tratamiento de errores de conectividad. |

**Entregable del Sprint:** flujo end-to-end demostrable: registrar pedido → generar ruta → asignar repartidor → consultar en móvil → actualizar estado → verificar en web.

**Pruebas críticas:** camino completo de estados; transición inválida; repetición de actualización; pedido tardío con espacio y sin espacio; ajuste manual que dejaría la ruta sobre capacidad; sincronización bajo reconexión.

### Sprint 4 — Confiabilidad, rendimiento y entrega (semanas 7–8)

**Sprint Goal:** entregar un MVP estable, evaluado con datos representativos y fácil de ejecutar o demostrar.

| Developer | Foco principal |
|---|---|
| 1 | Revisar persistencia, migraciones, integridad y errores de backend; corregir hallazgos. |
| 2 | Perfilado del algoritmo, carga/estrés y correcciones de rendimiento o concurrencia. |
| 3 | Corregir problemas de usabilidad, estados vacíos/error y validación del flujo web. |
| 4 | Corregir problemas de la app móvil, ejecución de E2E y preparación de demo. |

**Entregable del Sprint:** release candidata, suite de pruebas, resultados de volumen/carga/estrés, instrucciones de instalación y ejecución, documento de arquitectura/algoritmo y demo final.

**Regla de alcance:** no iniciar funciones P2 ni nuevas integraciones en este Sprint. Reservar al menos los últimos tres días laborables para regresión, arreglo de defectos y documentación.

## Ambientes y flujo de pruebas

### Ambientes

1. **Desarrollo local:** cada Developer levanta clientes, API y dependencias con configuración documentada. Usar `.env.example`; ningún secreto se versiona.
2. **Pruebas automatizadas:** base de datos aislada por ejecución o conjunto de pruebas, migraciones limpias y datos sintéticos/fábricas repetibles. No usar datos reales de clientes.
3. **Integración/demo:** ambiente compartido que replica configuración de producción a escala reducida; integra web, móvil, API y base de datos. Datos reiniciables para cada demo.
4. **Rendimiento:** ambiente separado, controlado y sin tráfico real; usar la misma versión candidata y conjuntos de datos sintéticos de alta demanda. No ejecutar pruebas de estrés contra producción.

### CI por cada Pull Request

Orden mínimo del pipeline, adaptado al stack que se escoja:

1. Formato, lint y análisis estático.
3. Pruebas de integración con dependencias locales o efímeras.
4. Build de web, API y móvil según el alcance del cambio.
5. Pruebas E2E críticas en integración nocturna y antes de release.
6. Reporte de cobertura y artefactos; bloquear integración si fallan checks obligatorios.

### Estrategia por nivel

- **Integración:** API + base de datos, transacciones de asignación, restricciones únicas, migraciones y eventos de estado.
- **Sistema/E2E:** tres flujos esenciales: pedido a entrega; pedido tardío; ajuste manual con actualización móvil/web.
- **Volumen:** poblar pedidos, repartidores, zonas y rutas con datos sintéticos representativos; verificar consistencia además de duración.
- **Carga:** reproducir la tasa de operaciones prevista para el día pico; medir latencias, errores y comportamiento del sistema.
- **Estrés:** aumentar carga gradualmente por encima del pico acordado; observar saturación, errores, recuperación y ausencia de corrupción de datos.
- **Análisis estático:** ejecutar en cada PR y registrar defectos relevantes y correcciones en el informe final.

Los valores exactos de volumen, concurrencia, duración y latencia se acuerdan antes del Sprint 4. Como propuesta inicial, fijar un escenario pico y otro de 2× el pico previsto, y establecer objetivos medibles para p95 de API, generación de rutas y propagación de estados. No se debe afirmar que el sistema soporta una carga hasta ejecutar y registrar la prueba correspondiente.

## Definition of Ready

Una historia puede entrar en Sprint Planning cuando:

- tiene objetivo de usuario y prioridad clara;
- criterios de aceptación comprobables;
- dependencias y reglas abiertas identificadas;
- puede completarse y demostrarse dentro de un Sprint;
- los Developers comprenden cómo probarla.

## Definition of Done

Un elemento solo está Done cuando:

- cumple todos sus criterios de aceptación y forma parte de un incremento integrado;
- análisis estático, build y pruebas de CI pasan;
- fue revisado por al menos otro Developer;
- maneja errores relevantes y no expone secretos ni datos sensibles;
- actualización de API, modelo o instrucciones está documentada;
- se verificó en el ambiente correspondiente y puede demostrarse.

Las historias de alto riesgo —asignación concurrente, pedidos tardíos, capacidad y sincronización— requieren pruebas explícitas de regresión antes de considerarse Done.

## Riesgos y mitigaciones

| Riesgo | Mitigación y responsable principal |
|---|---|
| Reglas de último momento, ventanas de entrega y capacidad no aclaradas | Resolver con Product Owner durante Sprint 1; Developer 2 demuestra casos límite antes de cerrar el algoritmo. |
| Tamaño de carga y tiempos esperados indefinidos | Acordar hipótesis de pico y umbrales en Sprint 1; validar mediciones en Sprint 4. |
| Dos pedidos consumen el mismo espacio o un repartidor recibe rutas solapadas | Operación transaccional/atómica y pruebas de concurrencia; Developer 1 y 2. |
| Web y móvil divergen al perderse o retrasarse conectividad | Definir fuente de verdad, idempotencia y política de reintento; probar desconexión/reconexión. |
| Integración de dos clientes consume el plazo | Contrato API temprano, historias verticales y prototipo de conexión en Sprint 1. |
| Integración de mapas o geocodificación amplía demasiado el alcance | Para MVP usar zona definida por negocio o mecanismo simple acordado; posponer proveedor externo salvo requisito imprescindible. |
| Cobertura de pruebas se deja para el final | Pruebas dentro de la historia y Definition of Done; CI desde Sprint 1. |
| Trabajo paralelo genera conflictos o módulos incompatibles | Contratos compartidos, PR pequeños, integración diaria y revisión cruzada. |

## Preguntas que debe cerrar el Product Owner en el Sprint 1

1. ¿Cuál es el límite por ruta y se mide en pedidos, paquetes, peso o volumen?
2. ¿Qué criterio hace que un pedido tardío sea compatible con una ruta ya armada?
3. ¿Qué debe ocurrir si todas las rutas están completas o no hay repartidores disponibles?
4. ¿Cuáles son los estados oficiales y las transiciones permitidas? ¿Se incluyen cancelado, fallido o reintento de entrega?
5. ¿Cómo se define una zona y qué se hace con una dirección fuera de las zonas configuradas?
6. ¿La hora deseada es una hora aproximada o una ventana de tiempo con límites estrictos?
7. ¿Qué significa “en tiempo real” en un criterio verificable de sincronización?
8. ¿Qué sistema operativo y dispositivos debe soportar la aplicación móvil? ¿El repartidor necesita operar sin conexión?
9. ¿Qué escala se usará en la prueba pico y cuáles serán los umbrales de aprobación?
10. ¿Se requiere seguimiento para clientes en este MVP, o se mantiene como opcional?

## Seguimiento y control

- Mantener un único Product Backlog ordenado por valor y riesgo.
- Mostrar en tablero historias, subtareas, bloqueos, pruebas fallidas y trabajo terminado; evitar reportar progreso por porcentaje de tareas incompletas.
- Medir en cada Sprint: Sprint Goal logrado, historias Done, defectos abiertos por severidad, tasa de pruebas CI y riesgos del siguiente incremento.
- No usar velocidad como cuota individual; después del Sprint 1, emplearla solo como referencia del equipo para pronosticar.
- En cada Review, demostrar software funcionando y recoger retroalimentación sobre reglas de negocio; actualizar el backlog inmediatamente.
- En Retrospective, elegir una mejora concreta, responsable y fecha de revisión para el siguiente Sprint.

## Clean Architecture y SOLID: aplicación obligatoria desde Sprint 1

La regla de dependencias y los criterios de revisión se definen en [CLEAN_ARCHITECTURE_SOLID.md](../arquitectura/ARQUITECTURA_REPOSITORIO.md). El backend conserva módulos de negocio; dentro de ellos Domain y Application son independientes de ORM/HTTP/SQL. Infrastructure implementa puertos y Presentation adapta HTTP/UI; bootstrap inyecta dependencias. El frontend y la posterior app móvil mantienen separación equivalente de presentación, aplicación y adaptadores.

| Integrante | Foco de la reorganización | Calidad compartida |
|---|---|---|
| Jhon Jumbo | Zona vertical e integración API/PostgreSQL | LSP/ISP y revisión de los cinco principios con el equipo |
| Alexis López | Frontend con servicios y gateways inyectados | Componentes sustituibles, SRP/OCP/DIP y E2E con Matías |
| Matías Morales | Composition roots, Docker/CI e infraestructura | Checker de imports/ciclos, fixture negativa e integración real |

No se crean silos de personas por capa. Cada historia debe terminar como corte vertical integrado y probado. El Sprint 1 mantiene 29 tareas y 60 h de tareas: HT-02 pasa de refinamiento de rutas a verificación de arquitectura. Refinar algoritmos/capacidad futura vuelve al Product Backlog. La arquitectura y SOLID son condiciones de Done en todos los Sprints posteriores; no se dejan para un refactor final.

Las funciones SQL existentes siguen siendo infraestructura y defensa de integridad. El dominio aplica y prueba sus políticas independientemente; sus adaptadores comparan semántica y traducen errores. No se atribuye cumplimiento a la aplicación por tener solo procedimientos SQL ni carpetas llamadas domain/application.

Cero dependencias prohibidas/ciclos en el alcance comprobado, revisión de los cinco principios y pruebas por nivel forman parte del cierre. El linter valida estructura y la revisión humana valida responsabilidades/intención. Las reglas y pruebas están especificadas; su implementación y ejecución corresponden al desarrollo posterior.
