# UNIVERSIDAD TÉCNICA DE AMBATO
## FACULTAD DE INGENIERÍA EN SISTEMAS, ELECTRÓNICA E INDUSTRIAL
**CARRERA:** Software
**ASIGNATURA:** Gestión de Pruebas e Implantación de Software
**NIVEL:** Sexto
**TEMA:** APE GPIS 5: Investigación sobre la Implantación de Software

---

## 2. Implantación en Servidores Locales
El despliegue en infraestructuras locales exige la gestión directa del hardware, el sistema operativo y el software intermedio (middleware). Los servidores de aplicaciones actúan como contenedores que proporcionan servicios de red, gestión de memoria y concurrencia.

### 2.1. Apache Tomcat
Es un contenedor de servlets y JavaServer Pages (JSP) ligero, ideal para aplicaciones web que no requieren el stack completo de Jakarta EE.
*   **Configuración:** Se fundamenta en la edición del archivo `conf/server.xml` [2]. Aquí se definen los conectores (puertos HTTP/HTTPS), los parámetros de hilos máximos para gestionar conexiones concurrentes y los certificados SSL/TLS. Las credenciales de administración se configuran en `tomcat-users.xml`.
*   **Despliegue:** 
    1. Compilar el código fuente para generar un archivo con extensión `.war`.
    2. Detener el servicio del servidor (recomendado para evitar bloqueos de memoria).
    3. Copiar el archivo `.war` en el directorio `webapps/`.
    4. Iniciar Tomcat; el motor desempaquetará el archivo automáticamente y montará el contexto de la aplicación.
    5. Como alternativa, utilizar el Tomcat Web Application Manager para cargar el artefacto mediante interfaz gráfica.

### 2.2. WildFly
Anteriormente conocido como JBoss, es un servidor de aplicaciones completo, modular y de alto rendimiento que soporta las especificaciones completas de Jakarta EE.
*   **Configuración:** Depende del modo de ejecución. Para un servidor único, se utiliza `standalone/configuration/standalone.xml` [3]. En este archivo se configuran subsistemas como el pool de conexiones a bases de datos (Datasources), los mecanismos de autenticación y los puertos de enlace.
*   **Despliegue:**
    1. Autenticarse en la consola de administración en el puerto 9990.
    2. Dirigirse a la sección *Deployments*.
    3. Subir el artefacto compilado (`.war` o `.ear`) y habilitarlo.
    4. Mediante línea de comandos (CLI), se ejecuta el script `jboss-cli.sh`, conectando a la instancia y ejecutando el comando: `deploy /ruta/al/archivo/app.war`.

### 2.3. GlassFish
Servidor de aplicaciones robusto, utilizado históricamente como la implementación de referencia para Java EE. 
*   **Configuración:** Se basa en una arquitectura de dominios. Cada dominio posee su propia configuración aislada, gestionada a través del archivo `domain.xml`. La administración se realiza predominantemente mediante la herramienta de terminal `asadmin`.
*   **Despliegue:**
    1. Iniciar el dominio principal: `asadmin start-domain domain1`.
    2. Ejecutar el comando de despliegue indicando la ruta del binario: `asadmin deploy /ruta/app.war`.
    3. Verificar el mapeo del contexto en la salida del terminal o mediante la consola de administración web en el puerto 4848.

### 2.4. IBM WebSphere
Servidor de aplicaciones de grado empresarial, optimizado para entornos corporativos transaccionales y de misión crítica que requieren un soporte exhaustivo de la especificación de Java.
*   **Configuración:** En su arquitectura tradicional se basa en perfiles y células, gestionados desde una Consola de Soluciones Integradas. En su versión moderna (WebSphere Liberty), la configuración se centraliza en el archivo `server.xml`, el cual es altamente componible, permitiendo cargar en memoria exclusivamente las características que el aplicativo demanda (ej. `jsp-2.3`, `jpa-2.2`) [6].
*   **Despliegue:** 
    1. Ingresar a la consola de administración web.
    2. Navegar hacia la sección de *Aplicaciones de empresa* y seleccionar la instalación de un nuevo archivo (`.ear` o `.war`).
    3. Asignar los mapeos de recursos JNDI definidos en el código hacia los orígenes de datos configurados en el servidor.
    4. Guardar la configuración en el repositorio de control maestro e iniciar el módulo de la aplicación.

## 3. Implantación en Plataformas en la Nube
Los entornos cloud abstraen la gestión del hardware físico, ofreciendo servicios bajo modelos de Infraestructura como Servicio (IaaS) o Plataforma como Servicio (PaaS). Esto facilita integraciones con flujos de integración y despliegue continuo (CI/CD).

### 3.1. Amazon Web Services (AWS)
AWS ofrece múltiples vías de despliegue. Para aplicaciones web y backends móviles, **AWS Elastic Beanstalk** es el servicio PaaS más directo.
*   **Configuración y Despliegue:** A través de la consola de AWS, se crea un entorno especificando la plataforma base (ej. Java, Node.js) [4]. Se carga el código fuente empaquetado o se conecta a un repositorio. Beanstalk provisiona automáticamente las instancias EC2, configura el proxy inverso (Nginx/Apache) y despliega el código.
*   **Seguridad:** Se gestiona mediante IAM (Identity and Access Management) para definir qué servicios pueden interactuar entre sí. El aislamiento de red se logra mediante VPC (Virtual Private Cloud) y los Security Groups actúan como firewalls a nivel de instancia.
*   **Escalabilidad:** Se configura a través de políticas de Auto Scaling. Se establecen umbrales (por ejemplo, si el uso de CPU supera el 75% durante 5 minutos) para que AWS instancie nuevos servidores automáticamente y los registre en el balanceador de carga (ELB).

### 3.2. Microsoft Azure
El servicio **Azure App Service** permite alojar aplicaciones web y APIs REST sin gestionar la infraestructura subyacente.
*   **Configuración y Despliegue:** Se aprovisiona un *App Service Plan* que define la región y el poder de cómputo [5]. El despliegue se automatiza conectando App Service a repositorios como GitHub o Azure Repos. Cada *push* a la rama principal desencadena un pipeline que compila y actualiza la aplicación en caliente utilizando *Deployment Slots* para evitar tiempos de inactividad (Zero Downtime Deployment).
*   **Seguridad:** Integración nativa con Microsoft Entra ID (antes Azure AD) para control de acceso y autenticación. Manejo de secretos mediante Azure Key Vault.
*   **Escalabilidad:** Soporta escalabilidad vertical (migración a un plan con mayor RAM/CPU con un clic) y horizontal (aumento automático de instancias basado en métricas de tráfico HTTP).

### 3.3. Google Cloud Platform (GCP)
**Google App Engine** es un entorno sin servidor (serverless) altamente optimizado para el escalado rápido.
*   **Configuración y Despliegue:** La configuración reside en un archivo `app.yaml` dentro del código fuente, donde se especifica el entorno de ejecución (ej. `runtime: java17`). El despliegue se realiza mediante el SDK de Google instalando la CLI localmente y ejecutando `gcloud app deploy`. GCP empaqueta la aplicación en un contenedor y la distribuye.
*   **Seguridad:** Las políticas de acceso se definen mediante Cloud IAM. La plataforma ofrece certificados SSL administrados de forma gratuita, enrutando todo el tráfico a través de HTTPS de manera predeterminada.
*   **Escalabilidad:** App Engine Standard escala a cero; si no hay tráfico, no hay instancias ejecutándose, lo que reduce costos. Ante una ráfaga de peticiones concurrentes, provisiona instancias en milisegundos.

## 4. Comparación de Enfoques: Local vs. Nube

| Criterio | Servidores Locales (On-Premises) | Plataformas en la Nube (Cloud) |
| :--- | :--- | :--- |
| **Costo** | Modelo CapEx (Gasto de Capital). Alta inversión inicial en servidores físicos, licencias y adecuación del centro de datos. Costo fijo independientemente del uso. | Modelo OpEx (Gasto Operativo). Pago por consumo real. Elimina la inversión inicial, pero requiere monitoreo financiero constante para evitar sobrecostos por picos de uso. |
| **Mantenimiento** | Control absoluto. El equipo interno es responsable del reemplazo de piezas, refrigeración, energía, actualizaciones del SO y parcheo de seguridad. | Responsabilidad delegada. El proveedor gestiona el hardware, hipervisores y (en PaaS) el sistema operativo. El equipo de desarrollo se enfoca únicamente en el código. |
| **Escalabilidad** | Limitada por el hardware físico existente. Escalar requiere procesos de adquisición, instalación y configuración manual que pueden tardar semanas. | Elástica y bajo demanda. Capacidad de multiplicar los recursos de forma automatizada en minutos para responder a incrementos de tráfico, contrayéndose cuando la demanda baja. |
| **Seguridad** | Retención total de los datos. Ideal para organizaciones con regulaciones de cumplimiento estrictas que exigen que la data no salga de sus instalaciones. | Modelo de responsabilidad compartida. El proveedor asegura la infraestructura física y de red; el cliente asegura los datos y las configuraciones de acceso. |

## 5. Conclusiones
La investigación determina que la elección entre servidores locales y plataformas cloud no depende de una superioridad técnica absoluta, sino del contexto del proyecto. La implantación local exige una administración de infraestructura compleja y es viable en escenarios donde el control físico de los datos es un mandato regulatorio. Por otro lado, la nube estandariza y acelera el tiempo de comercialización (time-to-market), delegando el mantenimiento del hardware al proveedor y ofreciendo una escalabilidad elástica, lo cual la convierte en la opción predominante para ecosistemas de software modernos y dinámicos.

## 6. Recomendaciones
*   Implementar pipelines de Integración y Despliegue Continuo (CI/CD) independientemente del entorno elegido (local o cloud) para minimizar el error humano durante la implantación.
*   En el caso de optar por infraestructuras en la nube, es imperativo establecer alertas de facturación y presupuestos (budgets) desde el inicio para evitar sobrecostos operativos derivados del escalado automático.
*   Utilizar contenedores (Docker) como estándar de empaquetado. Esto elimina las discrepancias entre los entornos de desarrollo, pruebas y producción, facilitando una migración transparente entre servidores locales y proveedores cloud en caso de requerir arquitecturas híbridas.

## 7. Referencias

[1] B. Coronado García, *Despliegue y puesta en funcionamiento de componentes software. UF1291*, 1.ª ed. Logroño, España: TUTOR FORMACIÓN, 2025.

[2] Apache Software Foundation, "Apache Tomcat 10.1 Configuration Reference," *tomcat.apache.org*. [En línea]. Disponible en: https://tomcat.apache.org/tomcat-10.1-doc/config/index.html. [Accedido: 14-nov-2026].

[3] Red Hat, "WildFly Admin Guide," *docs.wildfly.org*. [En línea]. Disponible en: https://docs.wildfly.org/30/Admin_Guide.html. [Accedido: 14-nov-2026].

[4] Amazon Web Services, "AWS Elastic Beanstalk Developer Guide," *docs.aws.amazon.com*. [En línea]. Disponible en: https://docs.aws.amazon.com/elasticbeanstalk/latest/dg/Welcome.html. [Accedido: 14-nov-2026].

[5] Microsoft, "Información general sobre App Service," *learn.microsoft.com*. [En línea]. Disponible en: https://learn.microsoft.com/es-es/azure/app-service/overview. [Accedido: 14-nov-2026].

[6] IBM, "Configuring WebSphere Liberty," *ibm.com*. [En línea]. Disponible en: https://www.ibm.com/docs/en/was-liberty/base. [Accedido: 14-nov-2026].