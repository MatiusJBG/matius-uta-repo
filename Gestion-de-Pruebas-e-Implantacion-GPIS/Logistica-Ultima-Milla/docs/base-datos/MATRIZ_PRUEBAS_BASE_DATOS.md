# Persistencia: apoyo a las pruebas del enunciado

**Repositorios:** backend y frontend son independientes, con configuración, lockfile y CI propios. Persistencia y API pertenecen a backend; frontend consume HTTP y una revisión del contrato, sin imports entre clones.

Este documento no añade casos obligatorios. Los casos del Sprint están en la matriz común y en las guías individuales. Los scripts SQL del manual sirven como apoyo técnico, sin convertirse en otra categoría de pruebas exigida.

| Caso del Sprint | Comprobación que usa persistencia |
|---|---|
| S1-CP-003 | La zona registrada se conserva y puede utilizarse al registrar pedidos. |
| S1-CP-005 | El pedido conserva dirección, fecha, hora y zona válidas. |
| S1-CP-009 | Creación y entrega se almacenan separadamente. |
| S1-CP-010 | Se admite un pedido para hoy. |
| S1-CP-015 | El recorrido web utiliza el mismo sistema central y conserva el registro. |

CP-003 incorpora nombre válido/vacío y CP-005 incorpora campos de pedido válidos/incorrectos; ambas comprobaciones usan API/DB reales. CP-016 es análisis estático. No se realizan pruebas unitarias por instrucción del equipo, aunque el Word las exige.

## Proyecto completo

El enunciado exige análisis estático, unitarias, integración, sistema, volumen, carga y estrés. Las tres últimas se ejecutarán con una cantidad significativa de pedidos, repartidores, zonas y rutas. El informe describirá cómo se generaron los datos, las condiciones de ejecución, los resultados y las mejoras propuestas. Al completar rutas y móvil se incorporará su comportamiento a los mismos tipos de pruebas: agrupación por zona/fecha, capacidad, asignación concurrente, pedidos tardíos, estados, ajustes manuales y sincronización móvil/web. No se fijan cifras de carga ni tiempos de respuesta que el enunciado no establece.
