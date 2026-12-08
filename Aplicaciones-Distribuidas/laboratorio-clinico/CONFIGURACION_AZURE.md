# Configuración en Azure (lo que no es código de la aplicación)

En Azure no se puede ejecutar nada de esto sin las cuentas y claves del equipo, por eso aquí se incluyen los archivos
para estudiarlos. Recorrido de una petición: cliente → DuckDNS → Azure Load Balancer → Nginx de vm1 o vm2 → API → Azure SQL.

## Archivos de configuración

| Archivo | Qué es y para qué sirve | Dónde se aplica |
|---|---|---|
| `deploy/azure/01_crear_infraestructura.sh` | Comandos `az` que crean toda la infraestructura: grupo `rg-lab-clinico` (Brasil Sur), red `vnet-lab`, firewall `nsg-lab` (abre 80 y 443; SSH solo desde la IP del administrador), balanceador `lb-lab` con su IP fija, y las dos VMs. | Portal y CLI de Azure |
| (dentro del anterior) balanceador | Sonda de salud HTTP a `/health` por el puerto 80 cada 5 s; reglas para 80 y 443; SSH por NAT (2201 a vm1, 2202 a vm2); una sola IP de salida a Internet. | Azure Load Balancer `lb-lab` |
| (dentro del anterior) VMs | `vm1` y `vm2`: Ubuntu 24.04, 2 vCPU (Standard D2s v4), en un conjunto de disponibilidad, sin IP pública propia. | Azure, grupo `rg-lab-clinico` |
| `deploy/azure/cloud-init.yaml` | Instala Docker, Docker Compose y rsync al crear cada VM. | vm1 y vm2 |
| `deploy/nginx/azure/vm1.conf` | Nginx de vm1: HTTPS en 443, reparte entre api1 y api2 (si una falla reintenta en la otra), sirve el portal en `/` y el panel en `/personal/`. El puerto 80 solo atiende la sonda y redirige a HTTPS. | vm1 (contenedor `vm1`) |
| `deploy/nginx/azure/vm2.conf` | Lo mismo para vm2, con api3 y api4. | vm2 (contenedor `vm2`) |
| `docker-compose.azure.yml` | Qué contenedores corre cada VM, con perfiles. vm1: api1, api2, Nginx, Kafka, publicador, consumidores y notificador. vm2: api3, api4, Nginx, publicador, consumidores y notificador. Las bases son servicios gestionados, no contenedores. | `--profile vm1` en vm1 y `--profile vm2` en vm2 |
| `deploy/azure/03_generar_entorno.py` | Genera `azure.env` con las variables de Azure (Azure SQL, secreto JWT, pasarela Stripe, correo SMTP). No se incluye el archivo generado porque lleva secretos. | Se copia a las dos VMs |
| `deploy/azure/02_cargar_base_azure.py` | Carga el esquema, los procedimientos, los triggers de replicación y los datos de prueba en Azure SQL y crea el usuario `lab_api` (los scripts SQL están en `db/`). | Azure SQL Database |
| `deploy/azure/04_copiar_proyecto.sh` | Copia el proyecto a las dos VMs por SSH (sin claves ni pruebas). | vm1 y vm2 |
| `deploy/azure/certbot/auth.sh` y `cleanup.sh` | Ganchos de certbot: crean y borran el registro DNS de validación en DuckDNS para obtener el certificado de Let's Encrypt. | vm1 y vm2 (certbot) |

## Equivalentes en el entorno local

| Archivo | Qué hace |
|---|---|
| `docker-compose.yml` | Reproduce todo en una computadora: un Nginx hace de balanceador, dos Nginx hacen de VMs, más Azure SQL, Supabase, MongoDB y Kafka en contenedores. |
| `deploy/nginx/lb.conf` | Imita al balanceador de Azure: reparte entre las dos "VMs". |
| `deploy/nginx/vm1.conf` y `vm2.conf` | Nginx de cada "VM" en local (HTTP, sin certificado). |

## Servicios configurados en sus propios paneles (no hay archivo)

| Servicio | Qué se configuró |
|---|---|
| DuckDNS | El dominio `lab-clinico-uta.duckdns.org` apunta a la IP del balanceador (`20.206.88.114`). |
| Let's Encrypt | Certificado HTTPS emitido en las VMs con certbot (validación DNS por DuckDNS) y renovación automática. |
| Azure SQL Database | Base principal `AppDistribuidas_2026_DB`; el firewall del servidor permite la IP del balanceador. |
| MongoDB Atlas | Base `lab_clinico` (colecciones `solicitudes` y `auditoria`); el acceso de red permite la IP del balanceador. |
| Supabase | Proyecto con el esquema de `supabase/esquema.sql` (copia de contingencia, solo lectura). |
| Stripe (modo de prueba) | Webhook hacia `https://lab-clinico-uta.duckdns.org/api/pagos/webhook/stripe` para los eventos de pago aprobado y fallido. |
| Gmail (SMTP) | Cuenta con contraseña de aplicación para enviar las notificaciones. |
