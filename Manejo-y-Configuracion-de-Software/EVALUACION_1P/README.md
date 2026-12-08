# Universidad [Nombre de la Universidad]  
## Facultad de [Nombre de la Facultad]  
### Carrera de Ingeniería en Software  

**Asignatura:** Manejo y Configuración de Software  
**Nombre del Estudiante:** Morales Aigaje Matias Benjamin 
**Fecha:** 07/10/2025

---

# Evaluación Práctica de Git y GitHub

## Instrucciones Generales

- Cada pregunta debe ser respondida directamente en este archivo **(README.md)** debajo del enunciado correspondiente.
- Cada respuesta debe ir acompañada de uno o más **commits**, según se indique en cada pregunta.
- Cuando se indique, deberán realizarse acciones prácticas dentro del repositorio (como creación de archivos, ramas, resolución de conflictos, etc.).
- Cada pregunta debe estar **etiquetada con un tag**, únicamente en el commit final correspondiente, con el formato: `"Pregunta 1"`, `"Pregunta 2"`, etc.

---

## Pregunta 1 (1 punto)

**Explicar la diferencia entre los siguientes conceptos/comandos en Git y GitHub:**

- `git clone`  
- `fork`  
- `git pull`


### Parte práctica:

- Realizar un **fork** de este repositorio en la cuenta personal de GitHub del estudiante.
- Luego, realizar un **clone** del fork en el equipo local.
- En este README, describir el proceso seguido:
  - ¿Cómo se realizó el fork?
  - ¿Cómo se realizó el clone del fork?
  - ¿Cómo se verificó que se estaba trabajando sobre el fork y no sobre el repositorio original?

**📝 Respuesta:**

Fork en GitHub:
<img src="img/fork.png"/>

Explicar la diferencia entre los siguientes conceptos/comandos en Git y GitHub:
- `git clone`  
- `fork`  
- `git pull`

El fork es una copia en GitHub para obtener control independiente, git clone baja una copia del repositorio al equipo, git pull sincroniza una rama local con los últimos cambios del remoto.

  - ¿Cómo se realizó el fork?
    - Se ingresó al repositorio original.
    - Se hizo clic en el botón Fork ubicado en la parte superior derecha.
    - Se seleccionó la cuenta personal del estudiante como destino.
    - GitHub generó una copia del repositorio en la cuenta personal.

  - ¿Cómo se realizó el clone del fork?
      
      En gitbash se colocaron los siguientes comandos:
      "git clone https://github.com/MatiusJBG/EVALUACION_1P.git
cd EVALUACION_1P"

  - ¿Cómo se verificó que se estaba trabajando sobre el fork y no sobre el repositorio original?
  Se confirma con un comando y el resultado que se ve en la imagen:
  <img src="img/forkcomand.png" />

  **TAGG DE LA PREGUNTA 1**
  <img src="img/TAGG1.png" />

---

## Pregunta 2 (1 punto)

**Configurar un archivo `.gitignore` para que ignore:**

- Todos los archivos con extensión `.log`.
- Una carpeta llamada `temp/`.
- Todos los archivos `.md` y `.txt`de la carpeta `doc/`. (Probar agregando un archivo `prueba.md` y un archivo `prueba.txt` dentro de la carpeta y fuera de la carpeta.)

### Requisitos:

1. Realizar un **primer commit** que incluya únicamente el archivo `.gitignore` con las reglas de exclusión definidas.
2. Realizar un **segundo commit** donde se explique en este README la función del archivo `.gitignore` y se muestre evidencia de que los archivos y carpetas indicadas no están siendo rastreadas por Git.

**Importante:**  
- Solo el **segundo commit** debe llevar el **tag `"Pregunta 2"`**.

**📝 Respuesta:**

1. Realizar un **primer commit** que incluya únicamente el archivo `.gitignore` con las reglas de exclusión definidas.

  - Creación y gitignore

  <img src="img/gitignore.png" />

  - Agregando los archivos a ignorar

  <img src="img/igno.png" />

    - **COMMIT 1 DE LOS CAMBIOS**

  <img src="img/commitigno.png" />

2. Realizar un **segundo commit** donde se explique en este README la función del archivo `.gitignore` y se muestre evidencia de que los archivos y carpetas indicadas no están siendo rastreadas por Git.

    - **Qué hace el gitignore?**

      El archivo `.gitignore` permite definir qué archivos o carpetas no deben ser rastreados por Git.  
      En este caso se configuró para ignorar:
        - Todos los archivos con extensión `.log`.
        - La carpeta `temp/`.
        - Los archivos `.md` y `.txt` dentro de la carpeta `doc/`.

    - **Prueba de que funciona el gitignore**

  <img src="img/pruebaf.png" />

  <img src="img/pruebaS.png" />

    - **COMMIT 2 DE LOS CAMBIOS**

  <img src="img/commit p2.png" />

  - **TAG de la PREGUNTA 2**

  <img src="img/p2.png" />

## Pregunta 3 (2 puntos)

**Utilizar Git Flow para desarrollar una nueva funcionalidad llamada `ingresar-encabezado`.**

### Requisitos:

- Inicializar el repositorio con Git Flow, utilizando las ramas por defecto: `main` y `develop`.
- Crear una rama de tipo `hotfix` con el nombre `ingresar-encabezado`.
- En dicha rama, **completar con los datos personales del estudiante** el encabezado que ya se encuentra al inicio de este archivo `README.md`.
- Realizar al menos un commit durante el desarrollo.
- Finalizar el hotfix siguiendo el flujo de trabajo establecido por Git Flow.

### En este README, se debe incluir:

- Los **comandos exactos** utilizados desde la inicialización de Git Flow hasta el cierre del hotfix.
- Una descripción del **proceso seguido**, indicando el propósito de cada paso.
- Una reflexión sobre las **ventajas de aplicar Git Flow**, especialmente en contextos colaborativos o proyectos de larga duración.

**Importante:**

- Deben realizarse varios commits durante esta pregunta.
- **Solo el commit final** debe llevar el **tag `"Pregunta 3"`**.
- El flujo debe respetar la estructura de Git Flow con las ramas `develop` y `main`.

**📝 Respuesta:**

- Inicializar el repositorio con Git Flow, utilizando las ramas por defecto: `main` y `develop`.
  - Evidencia del git flow init

  git flow init

   <img src="img/dev.png" />

- Crear una rama de tipo `hotfix` con el nombre `ingresar-encabezado`.

  git flow hotfix start ingresar-encabezado

  <img src="img/hot.png" />

- En dicha rama, **completar con los datos personales del estudiante** el encabezado que ya 

  <img src="img/dat.png" />

- Realizar al menos un commit durante el desarrollo.

  <img src="img/enca.png" />

- Finalizar el hotfix siguiendo el flujo de trabajo establecido por Git Flow.

  git flow hotfix finish ingresar-encabezado

  <img src="img/fin.png" />

<!-- Escribe aquí tu respuesta completa a la Pregunta 3 -->

---

## Pregunta 4 (2 puntos)

**Trabajo con Issues y Pull Requests**

### Parte teórica:

- Explicar qué es un **issue** en GitHub.
- Explicar qué es un **pull request** y cuál es su finalidad.
- Indicar la diferencia entre ambos y cómo se relacionan en un entorno de trabajo colaborativo.

### Parte práctica:

- Trabajar en la rama `develop`, ya existente desde la configuración de Git Flow.
- Crear un **issue** titulado `"Respuesta a la Pregunta 4"`, en el que se indique que su objetivo es documentar esta pregunta.
- Realizar los cambios necesarios en este archivo `README.md` para responder esta pregunta.
- Realizar un **commit** con los cambios y subirlo a la rama `develop` del repositorio remoto.
- Crear un **pull request** desde `develop` hacia `main` en GitHub.
- **Vincular el pull request con el issue creado**, de manera que al ser aprobado y fusionado, el issue se cierre automáticamente.
- **Aprobar** el pull request para que se haga el merge respectivo hacia `main`.

### En este README, se debe incluir:

- Un resumen del procedimiento realizado.
- El número y enlace del issue creado.
- El número y enlace al pull request.

**📝 Respuesta:**

- Explicar qué es un **issue** en GitHub.

  Un issue es una herramienta de GitHub para registrar tareas, errores, mejoras o preguntas relacionadas con un proyecto.

- Explicar qué es un **pull request** y cuál es su finalidad.

  Un pull request (PR) es una solicitud para integrar cambios de una rama (ej. develop) hacia otra (ej. main).

- Indicar la diferencia entre ambos y cómo se relacionan en un entorno de trabajo colaborativo.

  - Issue → plantea un problema o tarea pendiente.
  - Pull request → propone la solución a ese problema o tarea.
  - Relación: en un flujo colaborativo, un issue describe qué se debe hacer, y un pull request muestra cómo se resolvió. Al cerrar el PR, el issue puede cerrarse automáticamente.

- Trabajar en la rama `develop`, ya existente desde la configuración de Git Flow.


- Crear un **issue** titulado `"Respuesta a la Pregunta 4"`, en el que se indique que su objetivo es documentar esta pregunta.

  <img src="img/isue.png" />

  <img src="img/is1.png" />

- Realizar los cambios necesarios en este archivo `README.md` para responder esta pregunta.

  <img src="img/camb.png" />

- Realizar un **commit** con los cambios y subirlo a la rama `develop` del repositorio remoto.

 <img src="img/IS.png" />

- Crear un **pull request** desde `develop` hacia `main` en GitHub.

  <img src="img/pul.png" />


- **Vincular el pull request con el issue creado**, de manera que al ser aprobado y fusionado, el issue se cierre automáticamente.

  <img src="img/pul.png" />

- **Aprobar** el pull request para que se haga el merge respectivo hacia `main`.

  <img src="img/pull.png" />

  <img src="img/pull2.png" />





<!-- Escribe aquí tu respuesta completa a la Pregunta 4 -->

---

## Pregunta 5 (2 puntos)

**Resolver conflictos entre ramas y realizar un Pull Request**

### Requisitos:

- Crear dos ramas llamadas `ramaA` y `ramaB`, ambas a partir de la rama `develop`.
- En `ramaA`, crear un archivo llamado `archivoA.txt` con el contenido:  
  `Contenido A`
- En `ramaB`, crear un archivo con el mismo nombre (`archivoA.txt`), pero con el contenido:  
  `Contenido B`
- Intentar fusionar `ramaB` sobre `ramaA`, lo cual debe generar un conflicto.
- Resolver el conflicto combinando ambos contenidos.
- Realizar el merge de `ramaA` hacia `develop`.
- Crear un **pull request** desde `develop` hacia `main`.
- Una vez completado lo anterior, eliminar las ramas `ramaA` y `ramaB` tanto local como remotamente.

### En este README, se debe incluir:

- El procedimiento completo:
  - Cómo se crearon las ramas.
  - Cómo se generó y resolvió el conflicto.
  - Cómo se realizó el merge hacia `develop`.
  - Cómo se eliminaron las ramas al finalizar.
- El enlace al pull request.
- Una breve explicación de qué es un conflicto en Git y por qué ocurrió en este caso.

**📝 Respuesta:**

<!-- Escribe aquí tu respuesta completa a la Pregunta 5 -->

---

## Pregunta 6 (2 puntos)

**Realizar limpieza, explicar versionamiento semántico y enviar cambios al repositorio original**

### Requisitos:

- Trabajar en la rama `develop` del fork del repositorio.
- Eliminar los archivos `archivoA.txt` y `archivoB.txt` creados en preguntas anteriores.
- Realizar un merge desde `develop` hacia `main` en el repositorio local.
- Enviar los cambios de la rama `main` local a la rama `develop` del repositorio remoto (fork). Recuerde incluir todos los tags creados (6 tags).
- Finalmente, crear un **pull request** desde la rama `develop` del fork hacia la rama `main` del repositorio original (del cual se realizó el fork en la Pregunta 1). El titulo del pull request debe ser "NOMBRE APELLIDOS", en la descripción colocar el link de su repositorio de GitHub.

### En este README, se debe incluir:

- Una explicación del proceso realizado paso a paso.
- Una explicación del **versionamiento semántico**, indicando:
  - En qué consiste.
  - Sus tres componentes (MAJOR, MINOR, PATCH).
- El enlace al pull request creado hacia el repositorio original.
- Si hace falta agregar alguna evidencia adicional, agregue un tag adicional que sea `Version Final`.

**📝 Respuesta:**

- Trabajar en la rama `develop` del fork del repositorio.



- Eliminar los archivos `archivoA.txt` y `archivoB.txt` creados en preguntas anteriores.



- Realizar un merge desde `develop` hacia `main` en el repositorio local.



- Enviar los cambios de la rama `main` local a la rama `develop` del repositorio remoto (fork). Recuerde incluir todos los tags creados (6 tags).



- Finalmente, crear un **pull request** desde la rama `develop` del fork hacia la rama `main` del repositorio original (del cual se realizó el fork en la Pregunta 1). El titulo del pull request debe ser "NOMBRE APELLIDOS", en la descripción colocar el link de su repositorio de GitHub.





<!-- Escribe aquí tu respuesta completa a la Pregunta 6 -->
