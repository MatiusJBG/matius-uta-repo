# Validación final de workflows y bloqueo remoto

Los cuatro workflows pasan actionlint 1.7.12, binario oficial rhysd/actionlint para Windows, descargado y verificado contra su digest SHA-256 de GitHub Releases. Salida del análisis: sin errores, exit 0. ShellCheck no se ejecutó. También se validaron como YAML mediante js-yaml.

Los PR backend #3 y frontend #2 están en borrador y GitHub confirma mergeable=true, mergeable_state=clean. No hay conflictos con sus respectivas ramas develop. Main es la rama predeterminada de ambos repositorios.

Tras publicar una nueva revisión real, Actions volvió a devolver startup_failure con path BuildFailed, nombre vacío, cero jobs/check-runs y sin logs descargables. Actions está habilitado con allowed_actions=all. No se ha confirmado la causa interna del servicio; no hay evidencia que atribuya este fallo previo a jobs a npm, Docker o al código de aplicación. No se intentó remediarlo cambiando permisos generales, facturación ni haciendo merge sin controles.

Adicionalmente, los repositorios no tienen los secretos SONAR_HOST_URL/SONAR_TOKEN y el frontend no tiene SPRINT_REPOSITORY_TOKEN para el backend privado. Su configuración requiere un servidor Sonar accesible desde el runner y una credencial de lectura limitada al repositorio. No se copió la credencial personal de Git ni el token temporal local a Actions.

Ver ESTADO_REMOTO_CIERRE.json para los SHA y runs actuales. El servicio Sonar efímero local fue retirado tras exportar los resultados y revocar su token; el resto de contenedores no se modificó.
