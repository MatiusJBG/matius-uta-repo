# Sprint 03 · Matías Morales · Consulta móvil de rutas

**Planificación: 29/10/2026. Propuesta: una semana, D1–D5, sin fecha de inicio impuesta.** Capacidad: 15 h de tareas + 2 h Scrum + 3 h reserva por persona. Confirmar disponibilidad en Planning. Estado inicial: Por hacer / No ejecutado.

## 1. Dependencia permitida: entregas terminadas del Sprint 2

Este Sprint continúa el trabajo de S2: no se empieza desde main ni desde la base antigua de S1. Recibir los artefactos S2 indicados en tu sección siguiente, con commit completo, contrato, datos y evidencia. Guardar esas revisiones en tu registro de entrega y trabajar sobre una rama propia.

**La dependencia de S2 es obligatoria y previa al Sprint 3; no hay dependencias de trabajo nuevo de otro integrante durante S3.** Si un artefacto S2 necesario no está disponible o no supera su aceptación, registrarlo como prerrequisito pendiente y corregir/replanificar antes de comprometer esta historia. No sustituirlo por un mock, inventar un SHA ni convertir su terminación en una tarea S3 de un compañero.

En la inspección local del 29/10 solo se encontraron los módulos Zones/Orders y las revisiones corregidas de S1; no se acreditó implementación o cierre de S2. Esta es una planificación condicionada a su entrega, no un reporte de que S2 o S3 ya estén aprobados. Cada integrante verifica su base recibida; no se asigna a Matías un paquete nuevo del que deban esperar todos.

## 2. Reglas comunes de desarrollo y pruebas

- Dos repositorios Git: backend y frontend. Los prefijos backend/ y frontend/ identifican la raíz de cada uno, no un monorepo ni carpetas hermanas obligatorias. Cada aplicación conserva su configuración y lockfile.
- Clean Architecture y SOLID: núcleo puro en Domain/Application, puertos mínimos, adaptadores SQL/HTTP en Infrastructure, interfaz en Presentation y composición en Bootstrap. No admitir ciclos, secretos/ORM/IO en el núcleo o infraestructura concreta creada dentro de la UI.
- TypeScript estricto; validar entradas, parametrizar SQL y mapear errores. Reutilizar clientes, contratos, componentes y funciones existentes; no crear esquemas, migraciones, conexiones o algoritmos duplicados.
- PostgreSQL conserva el paquete canónico S2, sus funciones y permisos. API usa rol logistica_app; administración solo para fixtures autorizadas en un entorno aislado. No modificar datos de desarrollo, migraciones aplicadas ni permisos para acomodar un adapter.
- Conservar día de negocio America/Guayaquil, entrega YYYY-MM-DD/HH:mm e instantes de auditoría UTC. No cambiar contratos S2 que otro integrante consumirá congelados.
- S3 no añade ni exige unitarias. Los casos nuevos son integración, sistema web/móvil y análisis estático; no presentar mocks como API/DB real. Las campañas S2 de rendimiento se conservan como línea base, sin repetirlas como trabajo nuevo ni extender su aprobación a código S3 no medido.
- Código/archivo con un solo propietario durante S3. La revisión por pares y el merge final son actividades de aceptación; no condicionan desarrollar y demostrar una entrega individual sin código nuevo ajeno.
- No realizar el despliegue de DB por leer este MD; usar el procedimiento independiente ya recibido y la autorización aplicable al entorno. No incluir comandos de construcción PostgreSQL en estas guías.

## Entregas S2 que debes recibir

- S2-J02/J03/J04/J05: alta/disponibilidad/asignación y GET /couriers/{id}/route funcionando por HTTP con evidencia real y revisión identificada.
- S2-M02/M06: preparación/verificación de datos y resultados de rendimiento ya producidos, para reutilizar el enfoque de aislamiento y datos representativos. No volver a ejecutar la campaña S2 como tarea nueva.

Fijar la revisión backend Couriers S2. No necesitas la API Deliveries de Jhon ni operaciones de Routes de Cristian S3. Este Sprint crea el primer cliente nativo de lectura; marcar entregado desde móvil se programa después sobre la API S3 ya terminada.

## Historia y resultado

**HU-MOV-01:** como repartidor, quiero consultar mi ruta asignada, el orden de paradas y las direcciones desde una aplicación móvil para preparar la salida.

Entregar una app React Native Android con conexión real a Couriers S2. Alcance de lectura: ruta asignada, paradas y estados recibidos; sin crear pedidos, reasignar, actualizar estados, GPS, mapas o login nuevo. Seleccionar un repartidor de fixture o ingresar su UUID solo sirve en demo privada; no es autenticación ni autorización de producción.

## Ubicación y arquitectura móvil

Mantener dos repositorios Git. Añadir la app nativa dentro de frontend/mobile/ sin inicializar otro Git, sin convertir web en React Native y sin mover su src. Son dos aplicaciones en el repositorio frontend: web en la raíz y móvil en mobile; cada una tiene package.json/lockfile propios. No introducir workspaces ni actualizar las dependencias React de la web para satisfacer la app nativa.

Registrar una combinación compatible de React Native, React, Detox, Node, JDK, SDK y emulador. No usar latest a ciegas: verificar compatibilidad de Detox con la versión RN elegida. Android Studio/JDK/SDK y dispositivo/emulador disponibles son requisitos de tu entorno; no los proporciona Docker PostgreSQL. No prometer iOS desde Windows. Si el entorno no permite construir/ejecutar Detox, informar bloqueo; una captura de pantalla no se cuenta como automatización aprobada.

Estructura móvil: mobile/src/bootstrap para composición/configuración; mobile/src/features/assigned-route/{domain,application,infrastructure/http,presentation}; mobile/src/shared/ui para componentes nativos realmente reutilizados. Los casos reciben un puerto AssignedRouteGateway; Bootstrap crea el cliente HTTP nativo. No importar componentes React DOM ni clases backend en el bundle móvil. Que cada app tenga transporte propio no autoriza duplicar políticas de asignación.

## API S2 y configuración

GET /couriers/{id}/route devuelve `{item:null}` cuando el repartidor existe sin ruta activa; si existe ruta, item tiene routeId, zoneId, serviceDate, status y stops con orderId, position, deliveryAddress, deliveryTime y status. Un 404 informa repartidor inexistente. Ordenar visualmente por position recibida, sin crear una optimización nueva. No pedir otro endpoint para esta historia.

Configurar la URL Couriers en Bootstrap, sin contraseñas DB. localhost dentro de Android no debe suponerse el host de la API: usar una conexión local reproducible mediante red del emulador o redirección ADB y documentarla. Mantener cualquier permiso de HTTP local limitado a build de desarrollo/pruebas; no desactivar seguridad global ni añadir permisos de cámara/ubicación innecesarios.

Pantallas: selección de repartidor de demostración, ruta/paradas y estados de carga/vacío/error con refresco explícito. Después de refrescar o reabrir recuperar datos del servidor; no mostrar una entrega completada solo por modificar estado local. Preservar la identidad seleccionada según la configuración demo, sin almacenar secretos.

## Archivos exclusivos

- frontend/mobile/**: proyecto nativo, código, lockfile, configuración Android, lint/tipos propios y mobile/e2e/assigned-route.e2e.js.
- frontend/scripts/sprint03/mobile-system.mjs: orquestación de test nativo con backend S2/DB reales.
- frontend/docs/sprint-03/matias/**: reproducción, versiones y evidencia de dispositivo/emulador.
- frontend/eslint.config.js: únicamente añadir mobile/** a los ignores del ámbito web, con análisis móvil propio obligatorio. Ese archivo es de tu propiedad exclusiva en S3; no desactivar reglas web ni excluir el código móvil de toda revisión.

No editar src web, Dispatch, bootstrap web, raíz package.json/lockfile, APIs backend, contratos S2, harness o workflows comunes. El scaffolder puede crear ejemplos: retirarlos antes de entregar. No generar suites unitarias del ejemplo ni nuevas tareas para que Alexis adapte su trabajo a la app nativa.

## Subtareas y orden propio

- [ ] **S3-M01 · Verificar contrato Couriers y registrar versiones/entorno Android compatibles** (1 h; D1).
- [ ] **S3-M02 · Inicializar app nativa aislada en frontend/mobile y su ámbito propio de calidad** (3 h; D1–D2).
- [ ] **S3-M03 · Implementar modelo/puerto/caso y adaptador de consulta de ruta S2** (2 h; D2).
- [ ] **S3-M04 · Implementar selección demo y pantalla de ruta/paradas con carga/vacío/error** (4 h; D2–D3).
- [ ] **S3-M05 · Ejecutar S3-CP-005 con Detox Android y backend/DB S2 reales** (4 h; D4).
- [ ] **S3-M06 · Corregir hallazgos y entregar análisis S3-CP-006 y guía móvil** (1 h; D5).

**Total: 15 h.** Tu secuencia incluye implementación, pruebas y correcciones. Ningún paso requiere un commit nuevo de otro integrante del Sprint 3.

## Pruebas y criterios de aceptación

### S3-CP-005 · Sistema móvil

**Requisito del enunciado:** App del repartidor: consultar ruta asignada y orden de entregas.

**Datos:** App Android, API Couriers S2 congelada, repartidor y ruta asignada con paradas; variante sin ruta.

**Procedimiento:** Abrir app con identidad de demostración controlada; consultar ruta, orden y direcciones; refrescar/reabrir; probar sin ruta y fallo de conectividad local controlado.

**Esperado:** Datos de la ruta asignada y orden correctos desde API/DB reales; sin ruta y errores explícitos. No modifica estados ni simula entregas completadas.

**Herramienta:** Detox Android contra API S2/PostgreSQL reales.

Añadir tu propio resultado **S3-CP-006** de análisis estático. Registrar No ejecutado / Aprobado / Fallido / Bloqueado, revisión propia y de cada dependencia S2, entorno, datos, esperado/obtenido, evidencia y defecto. Variantes, repeticiones y regresiones previas no aumentan el número de casos S3.

## Reproducción que debes dejar disponible

Crear scripts propios en mobile/package.json para typecheck, lint, build:android:test y test:e2e; fijar la configuración Detox y dispositivo usados. Ninguno de esos scripts existe por la sola creación de este MD. El build nativo y su ejecución deben ser reales.

Desde frontend/mobile, después de preparar tu entorno:

```powershell
npm ci
npm run typecheck
npm run lint
npm run build:android:test
```

El orquestador frontend/scripts/sprint03/mobile-system.mjs recibe BACKEND_COURIERS_DIR, BACKEND_COURIERS_COMMIT, DATABASE_PACKAGE_DIR y configuración del emulador; usa el harness recibido, prepara fixture con SQL ya existente, levanta la API S2 y la expone a tu dispositivo. Lanza npm run test:e2e desde mobile, recoge reportes y detiene únicamente procesos/recursos temporales propios. No requiere un commit S3 ajeno.

Desde la raíz frontend, el comando futuro de aceptación es `node scripts/sprint03/mobile-system.mjs`. Si una herramienta nativa no funciona en tu plataforma, el resultado queda Bloqueado; una prueba manual solo se identifica como manual y no sustituye silenciosamente Detox. No marcar un pedido entregado: esta versión móvil es de consulta.

## Entrega y cierre

- Entregar rama/PR de tu alcance, contratos/reproducción y evidencia propia. Conservar los contratos y regresiones S2 recibidos; no calificarlos como trabajo nuevo.
- Defecto de la base S2: registrar y decidir alcance antes de comprometer trabajo dependiente. Defecto de tu módulo: corregirlo en tus archivos. No encargar a un compañero un requisito S3 nuevo para poder terminar tú.
- Revisión de arquitectura/SOLID y análisis se integra en tu entrega; no es un test adicional. No aprobar lo que no se ejecutó ni presentar evidencias de otro SHA como propias.
- Planning 30 min, Daily 10 min/día, Review 25 min y Retrospective 15 min: 2 h. Reserva 3 h para defectos/imprevistos; no añade funcionalidades.
- Done individual requiere ejecución reproducible con S2 congelado y sin código S3 ajeno, resultados propios y defectos relevantes resueltos. La promoción conjunta y la aceptación de negocio se revisan después; no se aprueban por crear estos MD.
