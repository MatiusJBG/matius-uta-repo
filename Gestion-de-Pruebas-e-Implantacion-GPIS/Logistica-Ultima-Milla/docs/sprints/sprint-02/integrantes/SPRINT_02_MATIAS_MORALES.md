# Sprint 02 · Matías Morales · Volumen, carga y estrés

**Planificación: 27/10/2026. Duración propuesta: una semana, D1–D5, sin fecha de inicio impuesta.** Capacidad: 15 h de tareas + 2 h de eventos + 3 h de reserva por persona, a confirmar en Planning. Las horas incluyen implementación, pruebas, revisión y documentación. Estado inicial: Por hacer / No ejecutado.

## 1. Base disponible y trabajo independiente

Backend recibido: `c8b191a1827d7ca3f38cbe324f858db8cb3d04c8`. Frontend recibido: `bd1ccfde90ac661957ab602118aa1b6c77746368`. Son las correcciones publicadas en `fix/sprint-01-review`. El 27/10/2026 main todavía contiene el inicio y develop no incorpora estas correcciones. Existe evidencia histórica local de los seis casos S1 aprobados, pero merge, CI remoto y aceptación formal siguen pendientes. No se ejecutaron de nuevo esas pruebas para elaborar este plan.

Trabaja en una rama propia desde la revisión recibida que corresponda, sin esperar a que se integre otra rama. No cambies la rama de otra persona. Si abres PR antes del merge de S1, usa como base la revisión corregida para mostrar solo tus cambios S2; la promoción final se coordina aparte.

Prerrequisitos existentes: Node 24.x desde 24.11 y menor que 25, npm 11, Docker Linux y paquete DB original por DATABASE_PACKAGE_DIR. Backend contiene `.ci/database-package.zip` y su manifiesto; SHA-256 del paquete: `334adc39ffc1c0c7771a9565d4c1b0469c9c63f184d3f2c3b88a09be34e48703`. Reutiliza extracción y harness existentes, sin otra cadena de migraciones. Cada ejecución usa su destino temporal autorizado; no tocar datos de desarrollo.

**Tus tareas solo dependen de tu propia secuencia y de esta base ya disponible.** No esperas un endpoint, contrato, fixture, PR, revisión o informe nuevo de otro compañero para producir y comprobar tu entrega. La revisión por pares y la integración final se conservan como actividades del equipo, sin convertirse en un bloqueo para empezar.

## 2. Reglas generales

- Backend Node/Express/Prisma/PostgreSQL y frontend React/Vite son repositorios separados, con configuración y lockfiles propios. Los prefijos backend/ y frontend/ identifican la raíz correspondiente; no son carpetas de un monorepo ni obligan a clonar juntos.
- Clean Architecture y SOLID: Domain tiene reglas puras; Application usa puertos mínimos; Infrastructure adapta SQL/HTTP; Presentation recibe casos de uso; Bootstrap construye dependencias. Sin ciclos ni framework/ORM/SQL/IO en el núcleo o adaptadores concretos dentro de presentación.
- TypeScript estricto, consultas parametrizadas, errores explícitos y mappers. No exponer secretos, SQLSTATE ni datos personales. Día de entrega YYYY-MM-DD y hora HH:mm en America/Guayaquil; auditoría como instantes UTC.
- Un propietario por archivo. Reutilizar clientes, contratos y fixtures existentes. No modificar el paquete SQL, permisos, manifiesto DB, lockfiles o workflows comunes para terminar una historia. Las funciones SQL existentes son defensas persistentes; las políticas también deben estar explícitas en el núcleo.
- No añadir ni exigir pruebas unitarias nuevas en S2. La aceptación se hará por integración real, sistema, estático y rendimiento según tu alcance. No retirar suites heredadas ni presentar mocks como evidencia de PostgreSQL.
- No rehacer zonas, registro o filtros ya existentes. Móvil, cambios de estado, pedidos tardíos dentro de rutas, mapas y autenticación nueva quedan fuera de esta semana. No crear UI de rutas que espere endpoints nuevos de otro compañero.
- Los problemas históricos de CI remoto/secretos se registran, sin inventar aprobación. Sus correcciones administrativas y el merge pendiente de S1 no son tareas bloqueantes de esta asignación.

## Historia y resultado

**HP-REN-01:** como equipo, quiero conocer el comportamiento del registro y consulta ya disponibles con datos y tráfico significativos para fundamentar mejoras con evidencia.

Tu trabajo es medir el flujo recibido, no revisar la entrega final de los nuevos módulos de tus compañeros. No necesitas HTTP Routes/Couriers ni una UI nueva. Resolver PR/Actions/secretos antiguos no es una tarea que bloquee a los otros tres.

## Alcance, datos y perfiles

Objetivo HTTP: API S1 fijada, mediante createPersistedApp/fábrica Prisma existentes. Medir GET /zones, GET /orders con filtros y POST /orders. No atribuir resultados a endpoints S2 de planificación/asignación. k6 envía HTTP; SQL solo prepara/comprueba datos.

Poblar zonas, pedidos, repartidores, rutas y paradas antes de medir. Propuesta parametrizable: 50 zonas, 100 repartidores y perfiles de 1.000/5.000/10.000 pedidos en al menos dos fechas. Mantener una parte pendiente y otra planificada; registrar distribución real por zona/fecha/estado. Las rutas resultan de los pedidos realmente planificados y la capacidad: no inventar su conteo.

Generar con create_zone/create_order/create_courier/set_courier_availability y generate_routes/assign_route ya existentes, con consultas parametrizadas y permisos autorizados. No usar APIs nuevas de Cristian/Jhon, crear tablas/permisos o modificar el paquete canónico/semilla común. Tu generador consume esas funciones y es exclusivo de rendimiento.

| Campaña | Mantener constante | Variar | Límite inicial propuesto |
|---|---|---|---|
| Volumen | Misma mezcla de lectura y concurrencia baja | 1.000/5.000/10.000 pedidos | 1 usuario virtual o consultas seriales |
| Carga | Perfil de 10.000 pedidos y mezcla definida | Tráfico representativo | 10 usuarios virtuales, 2 min tras calentamiento |
| Estrés | Perfil poblado y mezcla constante | 10 → 25 → 50 usuarios virtuales | 45 s/escalón; máximo 4 min y 50 usuarios |

Estos números son parámetros de experimento, no SLA ni requisitos numéricos del enunciado. Mezcla inicial de tráfico: 80% consultas válidas y 20% altas válidas. Calcular hoy/futuro desde el día real de Guayaquil. Identificar direcciones sintéticas por campaña/solicitud para reconciliar escrituras. No reintentar POST inciertos automáticamente.

Registrar recursos/versiones, digest DB, SHA backend, seed/dataset, calentamiento, duración, usuarios, throughput, p50/p95/p99, errores y comprobaciones de integridad. Repetir si el tiempo permite y no mezclar mediciones de máquinas diferentes. Si no se satura hasta el techo, informarlo así, sin afirmar capacidad máxima de producción.

Detener antes del techo ante falta de respuesta, riesgo de recursos o corrupción; registrar resultado, retirar carga y observar recuperación. No usar producción ni una base compartida. El reporte relaciona resultados con mejoras propuestas, sin cambiar código productivo en este Sprint.

## Archivos exclusivos

- backend/scripts/sprint02/performance/**: wrapper, generador/verificador y consumidores.
- backend/quality/k6/sprint02/**: escenarios de volumen/carga/estrés.
- backend/docs/sprint-02/matias/**: perfiles, resultados y mejoras; reportes pesados fuera de Git según la convención existente.

No modificar módulos, frontend, OpenAPI, package.json, lockfile, workflows ni harness canónico. Instalar k6 como CLI local; no añadirlo a las dependencias Node de los demás. Usar el digest y lifecycle recibidos de .ci/database-package.json y scripts/run-postgres-integration.mjs.

## Subtareas y secuencia propia

- [ ] **S2-M01 · Definir perfiles, límites seguros y entorno propio de rendimiento sobre API S1** (1 h; D1).
- [ ] **S2-M02 · Construir generador/verificador de datos significativos con SQL y harness existentes** (4 h; D1–D2).
- [ ] **S2-M03 · Ejecutar S2-CP-005 de volumen en tres perfiles con concurrencia baja constante** (3 h; D3).
- [ ] **S2-M04 · Ejecutar S2-CP-006 de carga sobre datos poblados y mezcla HTTP registrada** (2 h; D3–D4).
- [ ] **S2-M05 · Ejecutar S2-CP-007 de estrés acotado, recuperación e integridad** (3 h; D4).
- [ ] **S2-M06 · Entregar informe de resultados/mejoras y análisis S2-CP-008 de tus scripts** (2 h; D5).

**Total: 15 h.** Pruebas y correcciones incluidas; las dependencias son solo de tus pasos anteriores y de la base recibida.

## Pruebas de tu entrega

### S2-CP-005 · Volumen

**Requisito del enunciado:** Datos significativos de pedidos, zonas, repartidores y rutas.

**Datos:** Perfiles propuestos 1.000/5.000/10.000 pedidos, 50 zonas y 100 repartidores; rutas y paradas pobladas.

**Procedimiento:** Generar y comprobar datos; consultar la API S1 con concurrencia baja constante en los tres perfiles.

**Esperado:** Conteos/distribución reales, respuestas correctas y cero violaciones de integridad; medir efecto del volumen sin inventar SLA.

**Herramienta:** Generador propio + k6 + comprobación SQL de test.

### S2-CP-006 · Carga

**Requisito del enunciado:** Carga sobre un sistema previamente poblado.

**Datos:** Perfil de 10.000 pedidos; mezcla HTTP 80% lectura y 20% altas válidas.

**Procedimiento:** Calentamiento y 10 usuarios virtuales durante 2 min; registrar entorno y repetir si el tiempo lo permite.

**Esperado:** Reportar throughput, p50/p95/p99, errores y consistencia de escrituras; latencias como resultados, no umbrales académicos inventados.

**Herramienta:** k6 contra API S1 y PostgreSQL real.

### S2-CP-007 · Estrés

**Requisito del enunciado:** Estrés y observación de recuperación.

**Datos:** Mismo perfil poblado; escalones propuestos 10/25/50 usuarios.

**Procedimiento:** 45 s por escalón, techo de 50 usuarios y máximo 4 min; detener antes ante falta de respuesta/riesgo de recursos; retirar carga y observar.

**Esperado:** Informar saturación o ausencia de ella hasta el techo; errores, recuperación e integridad; no declarar capacidad máxima si no se alcanzó.

**Herramienta:** k6 contra API S1 y PostgreSQL real.

Producir también tu evidencia propia **S2-CP-008** de análisis estático. Registrar No ejecutado / Aprobado / Fallido / Bloqueado, entorno, commit, datos, esperado/obtenido, reporte y defecto. Las variantes no son nuevos casos. No esperar un reporte nuevo de otro compañero.

## Reproducción que debes entregar

Crear scripts/sprint02/performance/run.mjs con --profile volume|load|stress. El wrapper valida perfil y usa el harness recibido con un consumidor propio: API real en puerto efímero, preparación/verificación de datos, k6 y cierre de sus procesos. No iniciar/borrar recursos fuera del proyecto temporal comprobado.

El harness admite 600 s para su consumidor. Ejecutar perfiles por separado con duración menor; si preparación/medición no cabe, reducir el perfil inicial y documentar lo alcanzado. No editar el harness común para evitar un timeout ni presentar un perfil reducido como los 10.000 pedidos propuestos.

Los tres comandos de perfil son entregables por implementar, no scripts ya ejecutados. Desde backend, con k6 y entorno autorizado disponibles:

```powershell
npm ci
npm run typecheck
npm run lint
npm run build
node scripts/sprint02/performance/run.mjs --profile volume
node scripts/sprint02/performance/run.mjs --profile load
node scripts/sprint02/performance/run.mjs --profile stress
```

Guardar manifiesto por ejecución con conteo antes/después, resultados y verificación reproducible de integridad. Si usas extracción del zip canónico, reutilizar la validación recibida; no otra copia de SQL. No medir tu experimento contra un backend que incluya trabajo nuevo de otro integrante.

## Cierre de tu entrega

- Entregar rama/PR con cambios propios, ejecución reproducible y reporte de resultados y hallazgos. Este plan no acredita código implementado ni pruebas aprobadas.
- No editar los archivos comunes excluidos de tu alcance ni quitar reglas, errores o umbrales para aparentar cumplimiento. Si hay un defecto previo, registrar evidencia y alcance; no convertir un nuevo cambio de otro integrante en dependencia de tu historia.
- Planning 30 min, Daily 10 min/día, Review 25 min y Retrospective 15 min: 2 h. Reserva 3 h para imprevistos; no agregar funciones para consumirla.
- La entrega individual debe poder demostrarse sin el código nuevo de otro integrante. La revisión humana y promoción conjunta siguen pendientes hasta realizarlas; no se aprueban automáticamente por terminar esta guía.
