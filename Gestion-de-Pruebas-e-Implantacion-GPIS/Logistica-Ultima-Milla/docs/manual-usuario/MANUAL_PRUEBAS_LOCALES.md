> Actualización 20/10/2026: las ramas locales `fix/sprint-01-review` corrigen los bloqueos de código descritos originalmente. Consultar el [informe actualizado](../revision-local/2026-10-20/INFORME_CORRECCIONES_PREMERGE.md) y los README de los clones para los comandos actuales. La aceptación con PostgreSQL/Cypress/Sonar sigue pendiente.

# Manual de usuario · Ejecutar y probar el Sprint 1 localmente

**Revisión: 20/10/2026 · Windows/PowerShell 7.** Aplicaciones en repositorios separados: backend Node/Express/Prisma y frontend React/Vite. Este manual usa los scripts y las pantallas realmente entregados.

## 1. Estado de la versión revisada

- Backend `develop`: `3fa336d08ef457958484a6012be93bcb4973e119`.
- Frontend `develop`: `83bf08d8fb6ecdfa067f4525299c0f8fd7424f91`.
- Frontend instala, pasa tipos y compila con Node 24.19.0/npm 11.12.1.
- **Backend no supera instalación limpia:** el lockfile publicado omite dependencias `@emnapi/core` y `@emnapi/runtime`. El responsable debe corregirlo y comprobar `npm ci`. No sustituirlo por `--force` ni presentar una instalación modificada como entrega original aprobada.
- **El flujo web todavía tiene un bloqueo de contrato:** backend devuelve `{ items: [...] }`, pero los adaptadores frontend no leen `items`. Pueden mostrar listas vacías aunque existan datos y bloquear el selector de zona de pedidos. Corregir ambos adaptadores antes de aceptar la prueba de sistema.
- No hay Cypress, lint/Sonar frontend ni workflows entregados. La prueba web de este manual es manual; no se presenta como automatización Cypress existente.
- Docker no respondió durante esta revisión. No se acredita ejecución PostgreSQL ni aprobación de los seis casos.

Los pasos siguientes indican cómo reproducir los bloqueos y cómo probar la versión una vez corregidos. Si un paso falla, registrar el error y detener la secuencia dependiente; no declarar que el sistema funciona por ver solamente la pantalla o `/health`.

## 2. Preparación

Necesitas Node **24.x, desde 24.11.0 y menor que 25**, npm 11, Git, PowerShell 7, navegador y Docker Desktop con motor Linux activo. Node 26, actualmente instalado por defecto en esta máquina, queda fuera del rango declarado en ambos package.json. Instalar/seleccionar Node 24 y abrir una nueva terminal antes de continuar:

```powershell
node --version
npm --version
```

Cada comando npm siguiente se ejecuta con esas versiones. No hace falta que los dos clones sean carpetas hermanas. En este workspace están dentro de `GPIS-proyecto-final-ultima-milla`, junto al paquete `db-proyecto`.

Mantén tres terminales: backend, frontend y comprobaciones HTTP. Abre cada una directamente en la carpeta indicada mediante el explorador/editor; no copies rutas personales de otra máquina.

## 3. Actualizar los repositorios sin perder trabajo

En la terminal de **cada repositorio**, por separado:

```powershell
git status --short --branch
git remote -v
git branch --show-current
```

La revisión utilizó `develop` y los remotos oficiales backend/frontend del equipo. Si hay cambios locales o estás en otra rama, coordinar antes de cambiar de rama o actualizar. No ejecutar reset/clean ni un stash automático.

Con la rama acordada y el árbol limpio:

```powershell
git pull --ff-only
git rev-parse HEAD
```

Guardar ambos commits. Si Git informa divergencia, detenerse y resolverla con el equipo; no forzar una actualización ni descartar cambios.

## 4. Base de datos: condición previa

Se necesita una base `logistica` accesible con su esquema completo y el rol `logistica_app`. El backend entregado utiliza el paquete **externo** `db-proyecto`; no incluye una copia de Compose/SQL. Conservar ese paquete separado evita inventar otra cadena de migraciones.

La construcción, arranque y operación PostgreSQL se instruyen únicamente en el [manual independiente de base de datos](../instrucciones-base-datos/CREAR_Y_OPERAR_BASE_DATOS_DOCKER_POSTGRESQL.md). Este manual de usuario no duplica sus comandos de despliegue. Si la base ya existe, conservar sus datos y no reinicializarla para esta prueba.

Verificar con el responsable que Docker responda, la base esté disponible, las migraciones estén aplicadas y se disponga de la contraseña **del rol de aplicación**. El puerto del host puede variar: el README backend menciona 15432 en una máquina, mientras que la plantilla de base permite otro valor. Utilizar el puerto realmente configurado.

## 5. Configurar backend

En la raíz del clon backend, crear `.env` únicamente si no existe:

```powershell
if (-not (Test-Path -LiteralPath '.env')) {
    Copy-Item -LiteralPath '.env.example' -Destination '.env'
}
```

Editar localmente los valores siguientes; los marcadores deben sustituirse, no copiarse como credenciales:

```dotenv
PORT=3000
WEB_ORIGIN=http://127.0.0.1:5173
DATABASE_URL=postgresql://logistica_app:CONTRASENA_LOCAL_CODIFICADA@127.0.0.1:PUERTO_REAL/logistica
DATABASE_PACKAGE_DIR=CARPETA_DEL_PAQUETE_DB
```

- La contraseña procede de `APP_PASSWORD` del entorno local de base, no de POSTGRES_PASSWORD. Codificar caracteres reservados si los hubiera. No mostrar la URL completa en capturas/reportes.
- `DATABASE_PACKAGE_DIR` es la ubicación del paquete externo. Si `db-proyecto` está junto al clon backend, puede valer `../db-proyecto`; si no, usar su ubicación real. Esta variable la usan verificación/pruebas, no el arranque HTTP.
- No usar administrador en DATABASE_URL. El backend rechaza otro rol distinto de `logistica_app`.
- **CORS debe coincidir exactamente con la URL que abrirás:** `localhost` y `127.0.0.1` son orígenes distintos; lo mismo ocurre al cambiar el puerto.

Instalar con el lockfile del repositorio:

```powershell
npm ci
```

**Punto de parada de la versión revisada:** si aparece EUSAGE por dependencias ausentes del lockfile, el backend aún no es reproducible. Entregar el error al responsable para corregir el lockfile en su PR y repetir esta instalación limpia. No aplicar al repositorio la reparación de la copia diagnóstica usada en la revisión sin revisar el cambio.

Una vez corregido y con instalación exitosa:

```powershell
npm run db:verify
npm run typecheck
npm run typecheck:test
npm run lint
npm run build
npm run dev
```

Comprobar cada comando antes de pasar al siguiente. `db:verify` solo comprueba diez archivos del paquete, no conexión, migraciones ni integridad. `typecheck:test` compila los archivos de integración; no ejecuta pruebas unitarias.

`npm ci` genera Prisma localmente mediante postinstall, sin modificar tablas. `npm run dev` ocupa la terminal hasta Ctrl+C. Debe aparecer **«PostgreSQL conectado: zonas y pedidos habilitados»**. Si aparece «solo /health habilitado», falta DATABASE_URL: la aplicación de negocio todavía no funciona.

## 6. Configurar frontend

En otra terminal, desde la raíz del clon frontend:

```powershell
if (-not (Test-Path -LiteralPath '.env')) {
    Copy-Item -LiteralPath '.env.example' -Destination '.env'
}
```

Configurar en ese `.env`:

```dotenv
VITE_API_BASE_URL=http://127.0.0.1:3000
```

No incluir credenciales DB en variables VITE. Después:

```powershell
npm ci
npm run typecheck
npm run build
npm run dev
```

Abrir **http://127.0.0.1:5173/**. Mantener backend WEB_ORIGIN exactamente en ese valor. Reiniciar el proceso correspondiente después de cambiar sus variables.

Vite exige el puerto libre y no cambia silenciosamente a otro. La vista previa compilada usa 4173; si se usa `npm run preview`, ajustar backend WEB_ORIGIN a `http://127.0.0.1:4173` y reiniciar API. El flujo principal de esta guía usa 5173.

## 7. Comprobación HTTP inicial

En una tercera terminal PowerShell 7:

```powershell
$apiBase = 'http://127.0.0.1:3000'
Invoke-RestMethod "$apiBase/health"
$zonesResponse = Invoke-RestMethod "$apiBase/zones"
$zonesResponse.items
```

Esperado: health devuelve status ok y `/zones` devuelve un objeto con `items`, incluso cuando esté vacío. **Health 200 no verifica PostgreSQL**: con DATABASE_URL ausente la API arranca sin habilitar zonas/pedidos. Un 404 de `/zones` en ese modo no significa «no existen zonas».

Si `/zones` contiene datos y la web está vacía, revisar el adaptador frontend: en la versión revisada ese fallo está identificado. No borrar ni volver a cargar la base para resolverlo.

## 8. Prueba manual de usuario: CP-015

Realizar cuando estén corregidos el contrato y la configuración y los dos servicios estén disponibles:

1. Abrir **Zonas de Entrega**. Crear una zona de prueba con nombre reconocible y distinto, por ejemplo `Prueba Local 20-10`.
2. Pulsar **Actualizar** y recargar la página. La zona debe seguir en Zonas Operativas. No basta verla justo después de crear: ese resultado puede estar solo en el estado React.
3. Abrir **Pedidos (HU-PED-01)**. La zona creada debe estar en **Zona de Cobertura**. Si el selector está vacío pese a existir la zona en API, registrar fallo y detener el recorrido: no se ha aprobado CP-015.
4. Seleccionar la zona, ingresar dirección sintética como `Calle de Prueba 123`, fecha de mañana y hora `14:30`; pulsar **Crear Pedido**.
5. Comprobar la confirmación, el pedido visible, su identidad y estado pendiente. No usar datos personales reales.
6. Pulsar **Actualizar**, volver a abrir la pestaña y recargar la página. El pedido debe recuperarse de la API, conservando zona, dirección, fecha y hora.
7. Revisar error de formulario con un obligatorio sin completar. La comprobación real de rechazo del API corresponde a CP-005, no solo al mensaje visual.
8. Guardar evidencias, ambos commits y cualquier defecto. Un mensaje de éxito seguido por un listado vacío al refrescar es un fallo, no un resultado aprobado.

La versión entregada no contiene filtros visibles por fecha/zona. Esa parte de la tarea de consultas requiere completarse; no buscar un control que aún no existe.

## 9. Comprobar registro y fechas por API

Estas operaciones crean únicamente datos sintéticos de prueba en la base configurada. No ejecutarlas contra una base de producción.

```powershell
$apiBase = 'http://127.0.0.1:3000'
$zoneBody = @{ name = ('Prueba HTTP ' + (Get-Date -Format 'HHmmss')) } | ConvertTo-Json
$zoneResponse = Invoke-RestMethod "$apiBase/zones" -Method Post -ContentType 'application/json' -Body $zoneBody
$dayInEcuador = [DateTimeOffset]::UtcNow.ToOffset([TimeSpan]::FromHours(-5))
$tomorrowDelivery = $dayInEcuador.AddDays(1).ToString('yyyy-MM-dd')
$orderBody = @{
    zoneId = $zoneResponse.id
    deliveryAddress = 'Calle de Prueba 123'
    deliveryDate = $tomorrowDelivery
    deliveryTime = '14:30'
} | ConvertTo-Json
$orderResponse = Invoke-RestMethod "$apiBase/orders" -Method Post -ContentType 'application/json' -Body $orderBody
Invoke-RestMethod "$apiBase/orders/$($orderResponse.id)"
```

Esperado: pedido con UUID, estado pendiente, fecha/hora deseadas y createdAt/updatedAt del servidor. `createdAt` es un instante UTC, mientras que deliveryDate/deliveryTime son valores locales. Comparar sus significados, no exigir que sus cadenas coincidan.

Para comprobar recepción hoy, repetir el POST cambiando deliveryDate por `$dayInEcuador.ToString('yyyy-MM-dd')`. No implica generar ni insertar pedidos en rutas: ese módulo no forma parte de este incremento.

Para revisar rechazo sin provocar una excepción automática de PowerShell:

```powershell
$invalidResponse = Invoke-WebRequest "$apiBase/orders" -Method Post -ContentType 'application/json' -Body '{}' -SkipHttpErrorCheck
$invalidResponse.StatusCode
$invalidResponse.Content
```

Esperado: 400 y VALIDATION_ERROR, sin pedido creado. Para zona inexistente usar un UUID válido no registrado; el contrato actual devuelve 404/ZONE_NOT_FOUND. Las variantes pertenecen a CP-005; no aumentan el número de casos.

## 10. Ejecutar integración automatizada real

Solo cuando Docker funcione, el lockfile esté corregido y DATABASE_PACKAGE_DIR esté configurado. Desde backend:

```powershell
npm run test:integration:postgres
```

Este script inicia una **base temporal aislada**, ejecuta los scripts SQL originales y Jest/Supertest con Prisma/PostgreSQL reales, y limpia únicamente sus recursos temporales. No apunta a la base de desarrollo configurada en DATABASE_URL. Revisar el exit code y el resumen completo; conservar las salidas sin secretos.

No usar `npm run test:integration` como evidencia de PostgreSQL: si no existe TEST_DATABASE_URL, ese comando utiliza repositorios en memoria. No se ejecutaron pruebas unitarias en esta revisión y no se propone añadirlas.

No existe un comando Cypress entregado en frontend. No inventar `npm run test:e2e` ni instalar una suite diferente solo para afirmar que CP-015 pasó. Matías debe entregar su automatización; entretanto, el recorrido anterior es comprobación manual de sistema.

## 11. Registro de los seis casos

| Caso | Nivel | Comprobación |
|---|---|---|
| CP-003 | Integración | Zona válida y rechazo de nombre vacío mediante API/DB real |
| CP-005 | Integración | Pedido válido y rechazo de obligatorios/formato/zona inválidos |
| CP-009 | Integración | Separación entre registro y entrega |
| CP-010 | Integración | Registro para el día actual |
| CP-015 | Sistema | Recorrido completo web/API/DB y persistencia tras recarga |
| CP-016 | Estático | Análisis/correcciones backend y frontend |

Registrar No ejecutado, Aprobado, Fallido o Bloqueado con fecha/hora, herramienta, entorno, ambos commits cuando aplique, esperado, obtenido, evidencia y defecto. Compilar no aprueba estos seis casos. La evidencia Sonar backend publicada corresponde a una revisión anterior; no acredita análisis frontend ni el par actual.

## 12. Problemas comunes y cierre

| Síntoma | Acción |
|---|---|
| EUSAGE de npm ci backend | Corregir el lockfile con el responsable y repetir instalación limpia; no forzar versiones |
| Error del pipe Docker | Abrir Docker Desktop y esperar motor Linux; no continuar integración PostgreSQL mientras no responda |
| Health funciona, /zones y /orders devuelven 404 | Configurar DATABASE_URL y reiniciar API; health no implica módulos habilitados |
| Failed to fetch en navegador | Revisar API disponible y coincidencia exacta de WEB_ORIGIN con la URL de la web |
| API contiene items pero UI queda vacía | Corregir los adaptadores frontend para consumir items; no reinicializar DB |
| Lista de pedidos vacía cuando API falla | El frontend actual oculta errores; revisar la petición, registrar el defecto y corregir su manejo |
| Puerto 5173 ocupado | Detener la instancia propia o acordar otro puerto y ajustar CORS; Vite usa strictPort |
| Faltan lint/Sonar o Cypress frontend | Son entregas pendientes, no comandos disponibles |

Detener los procesos de backend/frontend con Ctrl+C en sus propias terminales. La base de desarrollo se conserva; no borrar volúmenes ni datos para terminar una prueba. Si se desea detenerla, seguir exclusivamente el manual de base de datos.
