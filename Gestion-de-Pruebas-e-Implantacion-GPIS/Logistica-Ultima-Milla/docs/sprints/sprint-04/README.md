# Sprint 04 · Cierre funcional independiente

**Propuesta del 04/11/2026:** una semana (D1–D5), 15 h de tareas, 2 h Scrum y 3 h de reserva por integrante. Total: 60 h. Las fechas y capacidad se confirman en el Planning.

## Objetivo

Cerrar el incremento con operación verificable: gestión de excepciones de entrega, consulta operativa de rutas, tablero web y ejecución móvil de entregas. La excepción API es un incremento autónomo; su consumo por interfaz se agenda después para no introducir una espera S4. No se promete despliegue, aceptación o integración si las revisiones del Sprint 3 no se reciben completas.

## Condición de entrada

Antes de iniciar, registrar en `BASE_PREVIA_SPRINT_04.json` los commits, contratos, datos y evidencias aprobadas de S3. La dependencia permitida es **solo trabajo S3 terminado y congelado**. Si falta un artefacto, se replanifica: ningún integrante debe construir código nuevo en S4 para desbloquear a otro.

| Integrante | Entrega S4 | Base S3 cerrada | Dependencia nueva S4 |
|---|---|---|---|
| Cristian Ango | Consulta operativa consolidada de rutas | Routes y Deliveries S3 | Ninguna |
| Jhon Jumbo | Excepciones de entrega y reintento controlado | Deliveries S3 | Ninguna |
| Alexis López | Tablero web de operación | APIs S3 congeladas | Ninguna |
| Matías Morales | Confirmación móvil de entregas | App móvil y Deliveries S3 | Ninguna |

- [Cristian](integrantes/SPRINT_04_CRISTIAN_ANGO.md)
- [Jhon](integrantes/SPRINT_04_JHON_JUMBO.md)
- [Alexis](integrantes/SPRINT_04_ALEXIS_LOPEZ.md)
- [Matías](integrantes/SPRINT_04_MATIAS_MORALES.md)

Cada integrante recibe el código/contrato S3 al inicio y trabaja en archivos propios. La promoción conjunta, el merge y la demostración final son posteriores a las evidencias individuales; no son una dependencia de implementación entre compañeros.

## Pruebas del incremento

Se planifican **5 casos**: dos de integración, dos de sistema y uno de análisis estático. Todos parten en **No ejecutado**. No se agregan ni exigen pruebas unitarias por la regla definida por el equipo. La campaña de volumen/carga/estrés de S2 se reutiliza como evidencia histórica y se puede repetir durante la aceptación final, pero no es un caso S4 adicional ni acredita código nuevo sin ejecución.

## Definition of Done individual

- Base S3 recibida y revisión identificada; contrato S3 conservado sin cambios incompatibles.
- Clean Architecture y SOLID: dominio/aplicación sin HTTP, Prisma, React Native o React; puertos pequeños; adaptadores en infraestructura y composición en bootstrap.
- TypeScript estricto, validación de entrada, errores controlados, sin secretos, SQL directo ni duplicidad de reglas de negocio en la interfaz.
- Un propietario por archivo durante S4; no cambiar migraciones, paquete DB, lockfiles, workflows, bootstrap común o código de otro alcance.
- Caso propio ejecutado contra HTTP y PostgreSQL reales cuando corresponda, resultado reproducible y análisis estático de su ámbito.
- Defectos relevantes corregidos o bloqueos documentados con entorno, revisión y evidencia. No se declara aprobado lo no ejecutado.

La regla de dos repositorios se conserva: backend y frontend son repositorios Git independientes. `backend/` y `frontend/` son solo prefijos de ubicación; no forman un monorepo.
