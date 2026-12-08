# Contrato HTTP verificado en la IP virtual

Único endpoint de catálogo: **http://10.63.141.200:90/api/products**.
La ruta /productos/ entrega WordPress, no la API.

- GET y POST: /api/products
- PUT y DELETE: /api/products/{id}
- No se consultan direcciones privadas de los backends.
- POST, PUT y DELETE nunca se reintentan automáticamente.

## Dos formatos reales

Flask devuelve un objeto:
```json
{"success":true,"count":1,"data":[{"id":1,"name":"Producto","price":12.5,"stock":3,"description":null,"image_url":null,"is_active":true}]}
```

.NET devuelve una lista directa:
```json
[{"id":1,"name":"Producto","price":12.5,"stock":3,"description":null,"imageUrl":null,"isActive":true}]
```

El cliente normaliza ambos formatos. Acepta campos adicionales como version sin exigirlos. Compartir procedimientos almacenados no implica que ambos servicios serialicen el JSON de la misma forma.

Las escrituras mantienen el contrato de Flask: name, price, stock, description e image_url; PUT también incluye is_active. El backend adjunto no acepta un token original de versión del cliente; no se afirma protección contra ediciones simultáneas entre usuarios.

## Detección de disponibilidad

Una cabecera explícita X-Read-Only tiene prioridad. Si el gateway usa esta señal, debe exponerla mediante Access-Control-Expose-Headers para el cliente web.

Sin señal explícita, se utiliza el contrato identificado en este despliegue: el objeto success/data corresponde a Flask y la lista directa corresponde al servicio .NET de consulta. Si llega .NET, se hace como máximo un GET adicional al mismo endpoint para comprobar si Flask también está atendiendo. Esto evita bloquear edición por una sola lectura asignada al backend de consulta.

Si las dos lecturas proceden del servicio de consulta, se conserva el catálogo en solo lectura. Si la segunda lectura falla, se mantiene la primera lectura válida. No se transforma ese fallo secundario en una falsa desconexión total.

Ya no se consulta /api/health periódicamente: se observó que esa solicitud podía recibir 404 mientras el catálogo respondía correctamente. Tampoco se depende de Allow, que no está expuesto por CORS en este despliegue.

La identificación por formato está ligada a estos dos contratos y al comportamiento actual del balanceador. Si cambian los contratos o la distribución, se debe proporcionar una señal explícita de disponibilidad de escritura desde Nginx. El frontend no configura las reglas de enrutamiento de POST/PUT/DELETE.

## Avisos

Solo lectura permanece mientras no se confirme Flask disponible. Al recuperar conexión aparece Conectado en verde durante cinco segundos; el polling no reinicia el plazo. Una caída cancela el aviso verde inmediatamente. Los errores internos del servidor no se presentan al usuario.

## Actualización y plataforma

El catálogo se consulta cada cinco segundos; no es un canal de eventos push. Los cambios confirmados desde la interfaz actualizan inmediatamente la lista.

Android y Apple permiten HTTP a la IP virtual configurada. En web se requiere CORS desde Nginx/los servicios. Una página HTTPS no debe apuntar a una API HTTP por contenido mixto.

Verificación: se observaron ambos contratos reales y el GET 404 de health; las comprobaciones contra producción se limitaron a lecturas. No se crearon, editaron ni eliminaron productos para diagnosticar este fallo.
