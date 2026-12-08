# Sprint 02 · Cuatro entregas independientes

**Propuesta del 27/10/2026:** una semana (D1–D5), 15 h de tareas por persona, 2 h Scrum y 3 h reserva. Total de tareas: 60 h. Las fechas y capacidad se confirman en Planning; las semanas siguientes siguen sujetas a replanificación del horizonte de dos meses.

## Estado analizado

Se leyeron los clones y las evidencias de cierre S1 y se actualizaron referencias con git fetch, sin cambiar ramas ni hacer merge/pull de los clones. Backend corregido publicado: c8b191a1827d7ca3f38cbe324f858db8cb3d04c8; frontend: bd1ccfde90ac661957ab602118aa1b6c77746368, ambos en fix/sprint-01-review. main conserva el inicio; develop conserva la entrega anterior. Las evidencias técnicas locales S1 constan aprobadas históricamente, pero CI remoto/merge/revisión/aceptación formal no están cerrados. No se ejecutaron pruebas de aplicación para elaborar esta planificación.

Zonas, pedidos, detalle API por ID, filtros web, composición, Cypress y runners PostgreSQL ya existen. La base contiene rutas, paradas, repartidores y funciones de generación/asignación. Todavía no existen módulos HTTP Routes/Couriers ni campañas k6 en las revisiones analizadas. El Sprint no vuelve a asignar preparaciones S1 ya realizadas.

## Reparto

| Integrante | Entrega autónoma | Base usada | Esperas por trabajo S2 ajeno |
|---|---|---|---|
| Cristian | Planificación/listado/detalle de rutas por HTTP | Backend y funciones SQL recibidos | Ninguna |
| Jhon | Repartidores y asignación por HTTP | Backend y funciones SQL; rutas creadas como fixtures propias | Ninguna |
| Alexis | Detalle de pedido y navegación con filtros conservados | API S1 ya publicada | Ninguna |
| Matías | Volumen/carga/estrés de registro/consulta existentes | API y paquete DB S1 | Ninguna |

- [Cristian: instrucciones completas](integrantes/SPRINT_02_CRISTIAN_ANGO.md).
- [Jhon: instrucciones completas](integrantes/SPRINT_02_JHON_JUMBO.md).
- [Alexis: instrucciones completas](integrantes/SPRINT_02_ALEXIS_LOPEZ.md).
- [Matías: instrucciones completas](integrantes/SPRINT_02_MATIAS_MORALES.md).

Cada MD incluye sus reglas, base, contrato, subtareas, pruebas y reproducción. No requiere anexos de contexto ni un endpoint nuevo del compañero. Cada persona crea seis subtareas por 15 h. El backlog y matriz de casos son registros de seguimiento, no archivos que todos deban editar durante la implementación.

## Independencia real y límite del incremento

Cristian y Jhon no se reparten capas de un mismo módulo: entregan módulos completos en carpetas distintas, con entries propias 3011/3012, fragmentos OpenAPI separados y tests propios. Reutilizan createApp/routers, Prisma y SQL ya disponibles. Ninguno modifica bootstrap/OpenAPI raíz, lockfiles o harness común. Alexis es el único autor de frontend y Matías añade solo scripts/datos de rendimiento en backend.

Se puede desarrollar, ejecutar y demostrar cada entrega sin esperar a otra. Integrar después las factories al servidor principal y agregar fragmentos al contrato requiere un cambio de composición coordinado, fuera de la aceptación individual. No se afirma que al cerrar S2 exista un nuevo flujo web de planificación/asignación completamente integrado: eso crearía la dependencia frontend/backend que se pidió evitar.

El código común ya disponible sí es una dependencia técnica y el entorno local debe funcionar. Ningún plan puede eliminar esa condición; aquí se elimina la espera por código nuevo de otro integrante. Los problemas de administración de GitHub se registran aparte y no se convierten en trabajo bloqueante nuevo del Sprint.

## Pruebas y cierre

**8 casos de aceptación:** 3 integración (rutas, repartidores, asignación concurrente), 1 sistema web, 1 volumen, 1 carga, 1 estrés y 1 análisis estático con evidencia separada de cada autor. No se añaden unitarias. Las variantes y ejecuciones repetidas no inflan el número de casos. Todos están No ejecutado.

Datos significativos y perfiles de rendimiento son propuestas experimentales, no cifras impuestas por el enunciado ni SLA. Las campañas solo cubren la API S1 fijada; no acreditan rendimiento de endpoints nuevos o del producto completo. La app móvil y la operación de entregas/pedidos tardíos se mantienen para incrementos posteriores.

Done individual: alcance propio implementado, contrato respetado, ejecución con recursos recibidos y evidencia propia, estático/revisión SOLID y defectos relevantes resueltos o bloqueo informado. La Review inspecciona las cuatro entregas; la promoción final requiere revisión e integración reales. No se marca una historia aprobada por la sola creación de estos MD.
