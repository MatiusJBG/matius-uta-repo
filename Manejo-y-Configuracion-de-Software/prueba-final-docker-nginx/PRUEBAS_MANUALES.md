# 🧪 Guía de Pruebas Manuales - net_mycs

## 🔧 Comandos Básicos de Docker Compose

### Iniciar Todos los Servicios

```powershell
# Desde la raíz del proyecto
cd c:\Users\Matius\Desktop\Universidad\MANEJO\prueba-final

# Iniciar en orden correcto (MySQL primero, luego los demás, proxy al final)
cd mysql
docker-compose up -d
cd ..

Start-Sleep -Seconds 10  # Esperar a que MySQL esté listo

cd moodle
docker-compose up -d
cd ..

cd wordpress
docker-compose up -d
cd ..

cd phpmyadmin
docker-compose up -d
cd ..

cd proxy-nginx
docker-compose up -d
cd ..
```

---

### Detener Todos los Servicios

```powershell
# Detener en orden inverso (proxy primero, MySQL al final)
cd proxy-nginx
docker-compose down
cd ..

cd phpmyadmin
docker-compose down
cd ..

cd wordpress
docker-compose down
cd ..

cd moodle
docker-compose down
cd ..

cd mysql
docker-compose down
cd ..
```

---

### Reiniciar un Servicio Específico

```powershell
# Reiniciar Moodle
cd moodle
docker-compose restart
cd ..

# Reiniciar WordPress
cd wordpress
docker-compose restart
cd ..

# Reiniciar MySQL
cd mysql
docker-compose restart
cd ..

# Reiniciar Proxy
cd proxy-nginx
docker-compose restart
cd ..
```

---

### Detener sin Eliminar Contenedores (stop)

```powershell
# Detener Moodle (sin eliminar)
cd moodle
docker-compose stop
cd ..

# Iniciar Moodle nuevamente
cd moodle
docker-compose start
cd ..
```

**Diferencia:**
- `down`: Detiene Y elimina contenedores (pero mantiene volúmenes)
- `stop`: Solo detiene contenedores (los contenedores siguen existiendo)
- `start`: Inicia contenedores previamente detenidos con `stop`

---

### Ver Logs de un Servicio

```powershell
# Ver logs de Moodle
cd moodle
docker-compose logs

# Ver logs en tiempo real (follow)
docker-compose logs -f

# Ver últimas 50 líneas
docker-compose logs --tail 50
cd ..
```

---

### Reconstruir Contenedores (rebuild)

```powershell
# Si cambias configuración, reconstruir
cd moodle
docker-compose up -d --force-recreate
cd ..
```

---

### Ver Estado de un Servicio Específico

```powershell
cd moodle
docker-compose ps
cd ..
```

---

## 🚀 Comandos de Verificación Rápida

### 1️⃣ Verificar Estado de Todos los Contenedores

```powershell
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
```

**✅ Resultado Esperado:**
```
NAMES                    STATUS                 PORTS
contenedor-proxy-nginx   Up (healthy)          0.0.0.0:80->80/tcp, 0.0.0.0:443->443/tcp
contenedor-moodle        Up (healthy)          80/tcp
contenedor-wordpress     Up (healthy)          80/tcp
contenedor-phpmyadmin    Up (healthy)          80/tcp
contenedor-mysql         Up (healthy)          3306/tcp
```

---

### 2️⃣ Verificar Red Docker

```powershell
docker network inspect net_mycs --format "{{range .Containers}}{{.Name}} {{end}}"
```

**✅ Resultado Esperado:**
Debe mostrar los 5 contenedores conectados a la red.

---

### 3️⃣ Verificar Volúmenes de Persistencia

```powershell
docker volume ls | Select-String "moodle|mysql"
```

**✅ Resultado Esperado:**
```
local     moodle_vol_moodledata
local     mysql_vol_dbdata
```

---

## 🔍 Pruebas por Servicio

### 📚 MOODLE

#### Ver Estado del Contenedor
```powershell
docker ps --filter "name=contenedor-moodle"
```

#### Ver Logs (Últimas 20 Líneas)
```powershell
docker logs contenedor-moodle --tail 20
```

#### Verificar Conexión a MySQL
```powershell
docker exec contenedor-moodle ping -c 3 contenedor-mysql
```

#### Ver Archivos de Datos
```powershell
docker exec contenedor-moodle ls -lh /var/www/moodledata
```

#### Acceso Web
```
http://moodle.local
```
**Usuario:** admin  
**Contraseña:** Admin@2024!

---

### 📝 WORDPRESS

#### Ver Estado del Contenedor
```powershell
docker ps --filter "name=contenedor-wordpress"
```

#### Ver Logs
```powershell
docker logs contenedor-wordpress --tail 20
```

#### Verificar Conexión a MySQL
```powershell
docker exec contenedor-wordpress ping -c 3 contenedor-mysql
```

#### Acceso Web
```
http://wordpress.local
```

---

### 🗄️ PHPMYADMIN

#### Ver Estado del Contenedor
```powershell
docker ps --filter "name=contenedor-phpmyadmin"
```

#### Ver Logs
```powershell
docker logs contenedor-phpmyadmin --tail 20
```

#### Acceso Web
```
http://phpmyadmin.local
```
**Usuario:** root  
**Contraseña:** Sup3rS3cur3M00dleW0rdPr3ss2024!

---

### 💾 MYSQL

#### Ver Estado del Contenedor
```powershell
docker ps --filter "name=contenedor-mysql"
```

#### Ver Logs
```powershell
docker logs contenedor-mysql --tail 20
```

#### Listar Bases de Datos
```powershell
docker exec contenedor-mysql mysql -uroot -p'Sup3rS3cur3M00dleW0rdPr3ss2024!' -e "SHOW DATABASES;"
```

**✅ Resultado Esperado:**
```
Database
information_schema
moodle
mysql
performance_schema
sys
wordpress
```

#### Verificar Tablas de Moodle
```powershell
docker exec contenedor-mysql mysql -uroot -p'Sup3rS3cur3M00dleW0rdPr3ss2024!' -e "USE moodle; SHOW TABLES;" | Select-Object -First 10
```

#### Verificar Espacio del Volumen
```powershell
docker exec contenedor-mysql du -sh /var/lib/mysql
```

---

### 🔀 PROXY NGINX

#### Ver Estado del Contenedor
```powershell
docker ps --filter "name=contenedor-proxy-nginx"
```

#### Ver Logs
```powershell
docker logs contenedor-proxy-nginx --tail 30
```

#### Ver Configuración Activa
```powershell
docker exec contenedor-proxy-nginx cat /etc/nginx/conf.d/default.conf | Select-String "server_name"
```

**✅ Resultado Esperado:**
```
server_name moodle.local;
server_name wordpress.local;
server_name phpmyadmin.local;
server_name _;
```

#### Probar Configuración de NGINX
```powershell
docker exec contenedor-proxy-nginx nginx -t
```

**✅ Resultado Esperado:**
```
nginx: the configuration file /etc/nginx/nginx.conf syntax is ok
nginx: configuration file /etc/nginx/nginx.conf test is successful
```

---

## 🧪 Pruebas de Conectividad

### Ping entre Contenedores

```powershell
# Moodle → MySQL
docker exec contenedor-moodle ping -c 3 contenedor-mysql

# WordPress → MySQL
docker exec contenedor-wordpress ping -c 3 contenedor-mysql

# phpMyAdmin → MySQL
docker exec contenedor-phpmyadmin ping -c 3 contenedor-mysql

# Proxy → Moodle
docker exec contenedor-proxy-nginx ping -c 3 contenedor-moodle

# Proxy → WordPress
docker exec contenedor-proxy-nginx ping -c 3 contenedor-wordpress

# Proxy → phpMyAdmin
docker exec contenedor-proxy-nginx ping -c 3 contenedor-phpmyadmin
```

**✅ Todos deben responder exitosamente.**

---

## 💾 Pruebas de Persistencia de Volúmenes

### Test de Persistencia: Moodle

```powershell
# 1. Crear archivo de prueba
docker exec contenedor-moodle touch /var/www/moodledata/test_persistencia.txt

# 2. Verificar que existe
docker exec contenedor-moodle ls -la /var/www/moodledata/test_persistencia.txt

# 3. Reiniciar contenedor
docker restart contenedor-moodle

# 4. Esperar 5 segundos
Start-Sleep -Seconds 5

# 5. Verificar que el archivo SIGUE existiendo
docker exec contenedor-moodle ls -la /var/www/moodledata/test_persistencia.txt

# 6. Limpiar
docker exec contenedor-moodle rm /var/www/moodledata/test_persistencia.txt
```

**✅ Si el archivo persiste después del reinicio, el volumen funciona correctamente.**

---

### Test de Persistencia: MySQL

```powershell
# 1. Crear tabla de prueba
docker exec contenedor-mysql mysql -uroot -p'Sup3rS3cur3M00dleW0rdPr3ss2024!' -e "CREATE DATABASE IF NOT EXISTS test_db; USE test_db; CREATE TABLE test_table (id INT, nombre VARCHAR(50));"

# 2. Insertar datos
docker exec contenedor-mysql mysql -uroot -p'Sup3rS3cur3M00dleW0rdPr3ss2024!' -e "USE test_db; INSERT INTO test_table VALUES (1, 'Prueba persistencia');"

# 3. Reiniciar MySQL
docker restart contenedor-mysql

# 4. Esperar 10 segundos
Start-Sleep -Seconds 10

# 5. Verificar que los datos SIGUEN ahí
docker exec contenedor-mysql mysql -uroot -p'Sup3rS3cur3M00dleW0rdPr3ss2024!' -e "USE test_db; SELECT * FROM test_table;"

# 6. Limpiar
docker exec contenedor-mysql mysql -uroot -p'Sup3rS3cur3M00dleW0rdPr3ss2024!' -e "DROP DATABASE test_db;"
```

**✅ Si los datos persisten después del reinicio, el volumen funciona correctamente.**

---

## 🌐 Pruebas de Acceso Web (Navegador)

### Verificar Archivo Hosts

```powershell
Get-Content C:\Windows\System32\drivers\etc\hosts | Select-String "moodle|wordpress|phpmyadmin"
```

**✅ Resultado Esperado:**
```
127.0.0.1 moodle.local
127.0.0.1 wordpress.local
127.0.0.1 phpmyadmin.local
```

### Ping a Dominios Locales

```powershell
ping moodle.local -n 2
ping wordpress.local -n 2
ping phpmyadmin.local -n 2
```

**✅ Todos deben responder desde `127.0.0.1`**

### Probar con cURL

```powershell
# Moodle
curl http://moodle.local

# WordPress
curl http://wordpress.local

# phpMyAdmin
curl http://phpmyadmin.local
```

**✅ Todos deben devolver HTML (no error 404 o 502)**

---

## 📊 Información del Sistema

### Uso de Recursos

```powershell
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}"
```

### Espacio Usado por Docker

```powershell
docker system df
```

### Tamaño de Volúmenes

```powershell
docker system df -v | Select-String "moodle|mysql"
```

---

## 🆘 Comandos de Solución de Problemas

### Reiniciar Todo

```powershell
# Detener todos
cd mysql; docker-compose down; cd ..
cd moodle; docker-compose down; cd ..
cd wordpress; docker-compose down; cd ..
cd phpmyadmin; docker-compose down; cd ..
cd proxy-nginx; docker-compose down; cd ..

# Iniciar en orden
cd mysql; docker-compose up -d; cd ..
Start-Sleep -Seconds 10
cd moodle; docker-compose up -d; cd ..
cd wordpress; docker-compose up -d; cd ..
cd phpmyadmin; docker-compose up -d; cd ..
cd proxy-nginx; docker-compose up -d; cd ..
```

### Ver Logs en Tiempo Real

```powershell
# Proxy
docker logs -f contenedor-proxy-nginx

# Moodle
docker logs -f contenedor-moodle

# MySQL
docker logs -f contenedor-mysql
```

### Entrar a un Contenedor (Shell)

```powershell
# Moodle
docker exec -it contenedor-moodle bash

# MySQL
docker exec -it contenedor-mysql bash

# Proxy
docker exec -it contenedor-proxy-nginx sh
```

---

## ✅ Checklist de Verificación Completa

```
☐ Todos los contenedores están "Up (healthy)"
☐ Los 2 volúmenes existen (moodle_vol_moodledata, mysql_vol_dbdata)
☐ Red net_mycs tiene 5 contenedores conectados
☐ Archivo hosts configurado correctamente
☐ Dominios .local responden al ping
☐ http://moodle.local se carga en el navegador
☐ http://wordpress.local se carga en el navegador
☐ http://phpmyadmin.local se carga en el navegador
☐ Base de datos 'moodle' existe en MySQL
☐ Base de datos 'wordpress' existe en MySQL
☐ Puertos directos (8081, 8082, 8083) NO funcionan
☐ Solo el puerto 80 está expuesto al host
☐ Prueba de persistencia de Moodle exitosa
☐ Prueba de persistencia de MySQL exitosa
```

---

## 🎯 Todo Funciona Si...

1. ✅ Los 5 contenedores muestran estado "healthy"
2. ✅ Los dominios .local cargan correctamente en el navegador
3. ✅ Los datos persisten después de reiniciar contenedores
4. ✅ NO puedes acceder vía localhost:8081, :8082, :8083
5. ✅ Solo el proxy expone el puerto 80

**¡Si todo esto funciona, tu configuración está perfecta! 🎉**
