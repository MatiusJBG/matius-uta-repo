# Sprint 03 · Continuación de S2 sin esperas entre integrantes

**Propuesta del 29/10/2026:** una semana (D1–D5), 15 h de tareas, 2 h Scrum y 3 h reserva por persona. Total: 60 h de tareas. Fechas/capacidad se confirman en Planning; no se cambia automáticamente la duración total de dos meses a un calendario de ocho sprints.

## Condición de entrada

Se analizó el plan S2 y se inspeccionaron los clones locales. Siguen en las revisiones corregidas de S1 y no se encontraron módulos Routes/Couriers ni app móvil implementados. No se hizo pull/merge ni se ejecutaron pruebas de aplicación para elaborar estos documentos. Este Sprint es una propuesta posterior a la entrega de S2; no acredita que S2 ya haya terminado ni que no existan avances en otras ramas no consultadas.

Recibir contratos, código, pruebas y revisiones S2 antes de comprometer cada historia. BASE_PREVIA_SPRINT_03.json deja revisiones pendientes en null, sin reutilizar SHA de S1 como si fueran de S2. Si falta un artefacto, se trata como entrada incompleta y se replanifica; no se obliga a otro integrante a construirlo durante S3 para desbloquear a un compañero.

## Reparto y dependencia previa

| Integrante | Entrega S3 | Depende de S2 ya terminado | Trabajo S3 ajeno requerido |
|---|---|---|---|
| Cristian | Mover/reordenar pedidos de rutas y gestionar pedidos tardíos por API | Routes C02–C05 | Ninguno |
| Jhon | API de estados, control de versión/idempotencia y cierre de ruta | Couriers/asignación J02–J05 | Ninguno |
| Alexis | Web para planificar, consultar y asignar rutas | Web A02–A05, Routes C03–C05 y Couriers J02–J05 | Ninguno |
| Matías | App Android de consulta de ruta asignada y paradas | Couriers J02–J05 y datos/evidencia M02/M06 | Ninguno |

- [Cristian: guía completa](integrantes/SPRINT_03_CRISTIAN_ANGO.md).
- [Jhon: guía completa](integrantes/SPRINT_03_JHON_JUMBO.md).
- [Alexis: guía completa](integrantes/SPRINT_03_ALEXIS_LOPEZ.md).
- [Matías: guía completa](integrantes/SPRINT_03_MATIAS_MORALES.md).

Cada guía contiene reglas, contrato, subtareas, datos, aceptación y reproducción. Hay seis subtareas por persona, todas con dependencia previa S2 y ninguna con dependencia nueva de otro integrante S3. Los CSV son seguimiento, no archivos que los cuatro deban editar simultáneamente.

## Separación de archivos y ejecución

Cristian modifica Routes y su entrada propia recibidos de S2. Jhon crea Deliveries y entrada 3013 independiente. Alexis es propietario de web/Dispatch y bootstrap web. Matías es propietario de frontend/mobile, su orquestador y solo el ajuste de alcance del ESLint raíz. Los dos mantienen apps distintas dentro del mismo repositorio frontend; no se crea un tercer Git ni un monorepo de ambos repositorios.

Alexis consume únicamente endpoints Routes/Couriers S2 congelados. Matías consume únicamente la consulta Couriers S2. Ninguno espera las nuevas operaciones o estados S3. Cada API backend prueba su negocio con datos originales y fixtures propias, sin pedir endpoints de otro autor.

Si Routes/Couriers S2 no comparten un commit, se pueden recibir dos checkouts inmutables del mismo repositorio backend. Los orquestadores de pruebas arrancan esas APIs sin alterar su código; el código React/native solo comunica HTTP. La integración principal sigue siendo necesaria para promoción del producto, pero no bloquea demostrar cada entrega.

## Pruebas y alcance del incremento

**6 casos:** tres de integración (ajustes, pedidos tardíos y estados), uno de sistema web, uno de sistema móvil y uno de estático con cuatro evidencias de autor. Todos No ejecutado. Variantes/regresiones no inflan el total y no se añaden unitarias.

Se reutilizan los perfiles/datos y resultados S2 como referencia; no se declaran aprobadas campañas de carga de código nuevo que no se haya medido. La app Android es de consulta en S3; marcar entregado desde móvil, reflejo inmediato en web y mediciones finales del producto integrado requieren un incremento posterior sobre la API de estados S3 ya terminada. No se presenta outbox como sincronización visible ya implementada.

Done individual requiere artefacto S2 registrado, alcance propio implementado, casos propios y estático con evidencia, revisión de capas/SOLID y defectos relevantes resueltos. Un bloqueo de herramientas nativas o servicios externos se informa y no se convierte en aprobación. La revisión humana, merge y aceptación del producto se realizan explícitamente.
