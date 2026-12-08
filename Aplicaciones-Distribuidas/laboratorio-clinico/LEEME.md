# Laboratorio clínico distribuido: paquete de estudio

Plataforma para gestionar un laboratorio clínico: reserva de citas, pago, resultados, tratamientos y reportes.
Este paquete trae el código completo y se ejecuta en una sola computadora con Docker, replicando la topología de Azure
(balanceador, dos "máquinas virtuales" con Nginx, cuatro APIs, Azure SQL, Supabase, MongoDB y Kafka).
Las claves reales de Azure y de los servicios externos no están incluidas.

## Ejecutar rápido

Necesitás Docker con Docker Compose v2 (recomendado 8 GB de RAM o más) y el puerto 8080 libre.

```bash
./iniciar.sh
```

Crea el archivo `.env` con claves aleatorias, levanta todo y espera a que responda. La primera vez tarda varios minutos
porque construye las imágenes y carga la base de datos. Si el puerto 8080 está ocupado: `LB_PUERTO=8090 ./iniciar.sh`.

Sin el script (por ejemplo en Windows): copiá `.env.example` a `.env`, completá `MSSQL_SA_PASSWORD`, `DB_PASSWORD`
(mínimo 8 caracteres con mayúscula, minúscula, número y símbolo) y `JWT_SECRET` (cualquier texto largo), y ejecutá
`docker compose up -d --build`.

| Qué | Dónde (puerto 8080) |
|---|---|
| Portal del paciente (Flutter) | http://127.0.0.1:8080/ |
| Panel del personal (Angular) | http://127.0.0.1:8080/personal/ |
| API REST | http://127.0.0.1:8080/api/... |
| Servicio SOAP (WSDL) | http://127.0.0.1:8080/soap?wsdl |

Usuarios de prueba (datos ficticios), todos con la contraseña `Lab2026!Prueba`:
`paciente1@labclinico.test`, `medico1@labclinico.test`, `lab1@labclinico.test`, `admin@labclinico.test`.

En local el pago y el correo están en modo simulado, no hace falta cuenta de Stripe ni de correo.

Para apagar: `docker compose down` (agregá `-v` para borrar también los datos y empezar de cero).

## Qué hay en cada carpeta

| Carpeta o archivo | Qué es |
|---|---|
| `api/` | API Flask: servicios REST y SOAP, replicación con Kafka, contingencia, correo y pagos |
| `apps/portal_paciente/` | Código del portal de pacientes (Flutter web) |
| `apps/panel_personal/` | Código del panel del personal (Angular) |
| `web/` | Las dos aplicaciones ya compiladas; Nginx las sirve desde aquí |
| `db/` | Scripts de Azure SQL: tablas, procedimientos, datos de prueba y replicación |
| `supabase/` | Esquema de la base de contingencia (PostgreSQL) |
| `docker-compose.yml` | Entorno local completo |
| `deploy/` | Configuración de Nginx y de las VMs de Azure (ver `CONFIGURACION_AZURE.md`) |
| `clientes/` | Cliente SOAP independiente de ejemplo |
| `tests/` | Pruebas de integración (con el entorno levantado) |
| `loadtest/` | Generador de pruebas de carga y de caídas |
| `docs/diagramas/` | Diagramas de la arquitectura y del flujo de replicación |

## Pruebas (opcional)

Con el entorno levantado:

```bash
python3 -m venv .venv && .venv/bin/pip install pytest requests "psycopg[binary]" pymongo zeep pypdf
API_URL=http://127.0.0.1:8080 .venv/bin/pytest tests -q
```

Las pruebas de resiliencia apagan y encienden contenedores a propósito.
