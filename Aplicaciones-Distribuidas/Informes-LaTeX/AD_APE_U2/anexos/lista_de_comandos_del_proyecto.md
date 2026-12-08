# Guía de Comandos - Proyecto APE 2: Sistemas Distribuidos (Implementación Nativa)

A continuación se detalla la lista ordenada de comandos utilizados para configurar la infraestructura, el servidor web, el diagnóstico de red y el balanceo de carga mediante NGINX de forma nativa en Ubuntu Server, Arch Linux y Windows.

---

## Fase 1: Configuración de Red y Conectividad

### 1. Configuración de Red estática en Ubuntu Server (Netplan)
Editar el archivo de configuración de red:
```bash
sudo nano /etc/netplan/00-installer-config.yaml
```
Aplicar la configuración de red:
```bash
sudo netplan apply
```

### 2. Habilitar ICMP (Ping) en el Firewall de Windows (Host)
Ejecutar en PowerShell como Administrador:
```powershell
New-NetFirewallRule -DisplayName "Permitir Ping VirtualBox" -Direction Inbound -Protocol ICMPv4 -IcmpType 8 -Action Allow
```

### 3. Verificación de conectividad (Ping)
Desde Arch Linux y Windows:
```bash
ping -c 4 192.168.56.10
ping -c 4 192.168.56.1
```

---

## Fase 2: Configuración del Servidor Web Nativo en Ubuntu Server

### 1. Actualización de repositorios e instalación de NGINX
```bash
sudo apt update
sudo apt install nginx -y
```

### 2. Verificación del estado del servicio
```bash
sudo systemctl status nginx
```

### 3. Creación de la página web principal
Editar el archivo HTML por defecto de NGINX:
```bash
sudo nano /var/www/html/index.html
```

### 4. Configuración del Cortafuegos (UFW) en Ubuntu
Permitir el tráfico HTTP en el puerto 80:
```bash
sudo ufw allow 80/tcp
```
*(Opcional si se requiere desactivar para pruebas aisladas)*:
```bash
sudo ufw disable
```

---

## Fase 3: Comunicación y Diagnóstico (TCP/IP y HTTP)

### 1. Instalación y prueba de Traceroute en Arch Linux
Solucionar bloqueo del gestor de paquetes si existe:
```bash
sudo rm /var/lib/pacman/db.lck
```
Instalar la herramienta:
```bash
sudo pacman -S traceroute
```
Ejecutar la traza de red hacia el servidor:
```bash
traceroute 192.168.56.10
```

### 2. Prueba de Traceroute en Windows
Ejecutar en la terminal de Windows:
```cmd
tracert 192.168.56.10
```

### 3. Monitoreo del flujo de peticiones en el Servidor
Ver los registros de acceso en tiempo real:
```bash
sudo tail -f /var/log/nginx/access.log
```

---

## Fase 4: Implementación del Balanceo de Carga Nativo (Round-Robin)

### 1. Creación de directorios para los dos servicios web (Nodos A y B)
```bash
sudo mkdir -p /var/www/web1 /var/www/web2
```

Crear el contenido de los archivos de prueba:
```bash
sudo nano /var/www/web1/index.html
sudo nano /var/www/web2/index.html
```

### 2. Configuración del archivo maestro `nginx.conf`
Respaldar el archivo original y crear el nuevo balanceador:
```bash
sudo mv /etc/nginx/nginx.conf /etc/nginx/nginx.conf.backup
sudo rm /etc/nginx/sites-enabled/default
sudo nano /etc/nginx/nginx.conf
```
*(Estructura con el bloque `upstream` apuntando a los puertos locales `8081` y `8082`, y el balanceador en el puerto `80`).*

### 3. Validación de sintaxis y reinicio de NGINX
Comprobar que no existan errores de sintaxis:
```bash
sudo nginx -t
```
Reiniciar el servicio para aplicar el balanceo de carga:
```bash
sudo systemctl restart nginx
```

### 4. Verificación final de logs de balanceo
Monitorear las peticiones entrantes desde los clientes para evidenciar la alternancia de nodos:
```bash
sudo tail -f /var/log/nginx/access.log
```