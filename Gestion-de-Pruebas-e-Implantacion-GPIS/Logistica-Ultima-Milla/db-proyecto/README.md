# Base de datos del proyecto

PostgreSQL en Docker para logística de última milla. Los 15 archivos de infraestructura, migraciones, semilla y pruebas se extrajeron del Anexo C del manual v5.0 sin modificar su contenido. El manual completo está en MANUAL_BASE_DATOS.md.

## Arranque de cada integrante

Instalar Docker Desktop, seleccionar contenedores Linux y esperar a que `docker info` responda. Descomprimir el paquete y abrir PowerShell dentro de esta carpeta.

```powershell
docker version
docker compose version
& .\database\scripts\New-DatabaseEnvironment.ps1
docker compose config --quiet
docker compose pull postgres
docker compose up -d --wait postgres
docker compose ps
docker compose exec -T postgres psql -X -U logistica_admin -d logistica -c 'SELECT version, applied_at FROM logistica.schema_migrations ORDER BY version;'
```

Si ya existe `.env`, conservarlo y omitir el generador. Cada integrante genera cuatro contraseñas propias. No compartir `.env`. Si 5432 está ocupado, cambiar POSTGRES_PORT en `.env`. Para dos instalaciones en la misma PC, usar también distintos COMPOSE_PROJECT_NAME.

Se crean la base `logistica`, el esquema `logistica`, cuatro roles técnicos, cuatro migraciones, once tablas (incluye schema_migrations), dos vistas y funciones de negocio. La API debe usar logistica_app; frontend y móvil consumen HTTP. Las credenciales locales están en `.env`.

## Datos de demostración opcionales

```powershell
docker compose exec -T postgres psql -X -v ON_ERROR_STOP=1 -U logistica_admin -d logistica -f /workspace/database/seeds/demo.sql
```

La semilla contiene 3 zonas, 3 identidades, 2 repartidores y 12 pedidos ficticios fechados el 20 y 26 de octubre de 2026. Repetirla no duplica IDs ni restablece filas modificadas. El arranque normal no la carga.

## Pruebas aisladas

```powershell
docker compose -f compose.test.yaml up --abort-on-container-exit --exit-code-from tests
$testExitCode = $LASTEXITCODE
docker compose -f compose.test.yaml logs --no-color tests
docker compose -f compose.test.yaml down
if ($testExitCode -ne 0) { throw 'Fallaron las pruebas de base de datos.' }
```

Usa otro proyecto, tmpfs y ningún puerto del host. Incluye integridad, permisos, idempotencia y concurrencia real al último cupo. Detener sus contenedores elimina los datos efímeros de prueba.

## Compartir con compañeros

Enviar `db-proyecto-compartir.zip`, creado junto a esta carpeta, o versionar estos archivos respetando `.gitignore`. El ZIP incluye archivos ocultos de configuración, SQL, scripts y manual; excluye `.env`, respaldos y resultados locales. Cada compañero ejecuta el arranque y opcionalmente la misma semilla.

Compose crea el contenedor y el volumen nombrado `logistica_postgres_data` en cada PC (el prefijo depende de COMPOSE_PROJECT_NAME). Compartimos la definición reproducible, no una carpeta interna de Docker. El volumen no viaja en el ZIP. `docker compose down` conserva los datos; `docker compose down --volumes` los elimina y no es un paso de instalación.

Para trabajar sin internet, en un equipo con la imagen descargada:

```powershell
docker image save -o postgres-imagen.tar postgres:18.6-alpine
# En el equipo receptor:
docker image load -i postgres-imagen.tar
```

Transferir ese TAR aparte. La disponibilidad de la etiqueta se comprueba con `docker compose pull`; no se sustituye silenciosamente la versión del manual.

## Transferir datos existentes

Para que otro integrante reciba los mismos datos actuales, generar un respaldo lógico según la sección 14 de MANUAL_BASE_DATOS.md. Usar `pg_dump -Fc -f` dentro del contenedor y `docker compose cp`; no redirigir binarios con `>` en Windows PowerShell 5.1.

El receptor primero levanta este paquete con sus propias credenciales (así existen los roles). Copia el `.dump` al contenedor y restaura en una base NUEVA, como `logistica_restore_check`, con `pg_restore --exit-on-error --no-owner`. Los comandos completos y las comprobaciones están en la sección 14.3. Para usar esa copia, el backend debe apuntar al nombre de la base restaurada. No ejecutar la semilla sobre una restauración para intentar reiniciar datos. No restaurar encima de una base activa.

Los respaldos pueden contener información personal: compartirlos por un canal privado. La copia de roles/contraseñas no forma parte del respaldo y cada equipo mantiene sus credenciales.

## Operación habitual

```powershell
docker compose stop postgres
docker compose start postgres
docker compose logs --tail 100 postgres
# Aplicar futuras migraciones sin borrar el volumen:
docker compose exec -T postgres sh /workspace/database/scripts/migrate.sh
```

No editar migraciones ya aplicadas: se verifican sus checksums. Agregar otra migración SQL para cambios futuros. No usar Prisma db push/Migrate como una segunda cadena de cambios.
