# Auditoría de la entrega de Matías · Sprint 1

## 1. Veredicto

**🔴 CAMBIOS REQUERIDOS: la validación del Sprint 1 no está completa.**

Guía evaluada: docs/sprints/sprint-01/integrantes/SPRINT_01_MATIAS_MORALES.md. Se usó como criterio documental, no como autorización para desplegar, recrear ambientes, fusionar ramas o ejecutar las tareas que enumera. La solicitud actual fue verificar e identificar faltantes/errores; no se modificaron código, ramas ni estados de aceptación durante esta auditoría.

Fecha de auditoría: 2026-10-20T18:57:22-05:00. Revisión backend: `dfc1c7d643f8fee626dedc2ca111412551e657ba`; frontend: `73e8e7fd4aa334173b2ee730a1094c841dd3e8f9`.

| Tarea de Matías | Estado | Evidencia / faltante |
|---|---|---|
| S1-T03 · CI, Sonar e integración | Parcial | Workflows con tipos/lint/build/regresiones existen. Ninguno ejecuta Sonar; frontend no ejecuta Cypress; backend solo ejecuta integración en memoria. Faltan ejecución remota y reportes. |
| S1-T24 · E2E Cypress real | Parcial, sin aceptación | Existe una suite contra API real. Cypress 16.2.0 informa binario no instalado. Faltan ejecución con web/API/DB aislada y reporte con ambos commits, contrato, datos y esperado/obtenido. |
| S1-T25 · Consolidación | Parcial | Hay matriz de seis casos y evidencia válida de cuatro integraciones. CP-015/CP-016 carecen de resultados finales; las referencias de evidencia de esas filas todavía apuntan al informe histórico previo. |
| S1-T29 · Aceptación general | Parcial | Checklist sin actualizar, revisión de negocio pendiente, dos fallos técnicos adicionales confirmados y cierre remoto no acreditado. Esta auditoría identifica los criterios pendientes, no declara aprobación del producto. |

## 2. Bloqueantes de cierre

### P1 · CP-015 no ejecutado

El paquete Cypress existe pero no su binario. `cypress version` mostró:

```text
Cypress package version: 16.2.0
Cypress binary version: not installed
Electron version: not found
Bundled Node version: not found
```

Tener el archivo zones-orders.cy.js no prueba que el recorrido web completo funcione. La guía exige crear zona/pedido desde web, recargar y recuperar datos de persistencia real. Esta auditoría no afirma que ese recorrido falle: no hay ejecución válida para aprobarlo.

Responsable: Matías coordina entorno/ejecución/evidencia; Alexis corrige la UI si la ejecución encuentra fallos.

### P1 · S1-T03 no contiene todas las etapas exigidas

Frontend .github/workflows/ci.yml:23 omite descargar el binario Cypress y el job termina en npm test (HTTP/DOM). No hay job E2E que levante API/PostgreSQL con revisión fija. Ningún workflow llama a Sonar ni conserva reportes mediante upload-artifact. Backend ci.yml:33 usa test:integration, cuyo harness selecciona memoria cuando falta TEST_DATABASE_URL; no ejecuta test:integration:postgres.

Esos jobs sí sirven como regresión rápida. No acreditan la orquestación CI/Sonar/Cypress solicitada por T03. La integración real local ya aprobada no se invalida por esta ausencia de CI, pero tampoco equivale a una ejecución remota.

### P1 · CP-016 no tiene dos análisis Sonar de las revisiones actuales

Backend conserva evidencia histórica del 18/10/2026 para b943483b37e76a1e26b04a4faabc0fb813e246f1. No es el backend actual. Frontend contiene sonar-project.properties, pero no un reporte actual equivalente. Los análisis estáticos rápidos de esta auditoría sí pasaron; no reemplazan la evidencia Sonar exigida en la guía.

### Cierre documental y remoto

La guía de Matías, línea 9, todavía dice No ejecutado; los cuatro casos PostgreSQL ya están aprobados. Los cuatro checkboxes de tarea y los ocho criterios siguen sin evaluación anotada. Eso no significa que las cuatro tareas estén vacías: están parcialmente realizadas.

La exclusión de pruebas unitarias en la línea 29 contradice la instrucción posterior de revisión y las pruebas añadidas. Debe explicarse qué criterio vigente se aplica; no eliminar pruebas para ajustar retrospectivamente la evidencia.

La entrega final necesita un par de revisiones candidato, defectos/responsables/reejecuciones y una aceptación del producto en Review. La publicación/configuración remota de main y las ejecuciones de GitHub Actions siguen pendientes de verificación según el registro anterior; no se consultó de nuevo GitHub en esta auditoría y no se afirma un estado remoto actual distinto.

## 3. Errores de código confirmados

### MAT-S1-ERR-01 · P2 · Cerrar una alerta transforma un fallo de consulta en vacío

Ubicación frontend: src/features/zones/presentation/hooks/useZones.ts:33 y src/features/zones/presentation/components/ZoneManagementView.tsx:68.

Reproducción ejecutada con React/DOM simulado y el componente real:

1. getAll rechaza con API no disponible.
2. La interfaz presenta el error y oculta ZoneList.
3. Se pulsa Cerrar notificación.
4. clearFeedback llama a clearError, loadError queda null y aparece No hay zonas registradas.
5. getAll se ejecutó una sola vez: no hubo consulta exitosa ni recarga.

Impacto: el usuario interpreta ausencia de zonas cuando realmente falló la consulta. Es el mismo tipo de falsa señal de vacío que la revisión anterior buscaba eliminar.

Corrección requerida: separar el cierre visual del aviso del estado de carga fallida. El estado de consulta solo debe pasar a éxito/vacío después de una consulta exitosa. Añadir la regresión cerrar error → estado fallido conservado → reintentar con éxito.

### MAT-S1-ERR-02 · P2 · Timeout durante lectura de respuesta evita la advertencia de alta sin confirmación

Ubicación frontend: src/shared/infrastructure/http/httpClient.ts:73–107. El try/catch cubre fetch, mientras response.json/response.text están fuera.

Reproducción ejecutada con HTTP local real: el servidor envía cabeceras 201 inmediatamente y retrasa el cuerpo; el cliente tiene timeout de 100 ms. Se obtuvo:

```json
{"errorName":"TimeoutError","message":"The operation was aborted due to timeout","isHttpError":false,"uncertainWriteWarning":false}
```

Impacto: se pierde el aviso Consulta el listado antes de volver a registrar la operación. La respuesta puede corresponder a un alta ya aplicada y el usuario podría repetirla. No hay reintento automático ni se demostró un duplicado en producción; el fallo confirmado es la pérdida del tratamiento/mensaje previsto.

Corrección requerida: cubrir también la lectura del cuerpo con el manejo del plazo de espera y conservar HttpError/estado cuando corresponda. Añadir regresiones para timeout después de cabeceras, en respuesta exitosa y de error, verificando una sola escritura.

Las 28 pruebas existentes no cubren estos dos casos. No se añadieron ni modificaron suites dentro de los clones durante esta auditoría; las reproducciones fueron diagnósticos temporales.

## 4. Qué está verificado

| Comprobación | Resultado |
|---|---|
| Frontend typecheck, lint y build | Ejecutados de nuevo: exit 0 |
| Frontend npm test | Ejecutado de nuevo: 28/28, 0 omitidas |
| Backend typecheck, typecheck:test, lint y build | Ejecutados de nuevo: exit 0 |
| Backend test:unit | Ejecutado de nuevo: 3/3 |
| PostgreSQL | Se verificó la evidencia previa: 34/34, SQL y concurrencia PASS. No se repitió la suite DB; el diff confirma que fuentes, Prisma, scripts, tests, package.json y lockfile backend son idénticos a la revisión ejecutada. |
| Paquete DB externo | Los diez hashes de la evidencia coinciden con los archivos actuales |
| Contrato | Copias backend/frontend idénticas tras normalizar LF; revisión/hash registrados |
| Árboles Git | Ambos limpios antes y después de las comprobaciones |

**Cuatro de seis casos del catálogo están aprobados**: CP-003/005/009/010. Es un recuento de casos, no una estimación porcentual del trabajo de Matías ni de horas completadas.

## 5. Checklist para cerrar la parte de Matías

- [ ] Corregir MAT-S1-ERR-01 y MAT-S1-ERR-02 con sus regresiones; Alexis es dueño funcional de frontend y Matías verifica la integración.
- [ ] Instalar/verificar el binario Cypress y ejecutar la suite contra web/API/PostgreSQL de pruebas reales.
- [ ] Guardar reporte CP-015 con backendCommit, frontendCommit, contrato/hash, datos, esperado/obtenido y resultado.
- [ ] Completar T03 con la automatización E2E de revisión backend fija y los análisis/reportes requeridos; separar regresión rápida y aceptación real.
- [ ] Ejecutar Sonar backend/frontend de los commits finales; registrar puertas de calidad y hallazgos dentro de CP-016.
- [ ] Actualizar la guía de Matías y los enlaces/resultados de la matriz, conservando el informe previo como evidencia histórica.
- [ ] Consolidar defectos, responsables y reejecuciones; completar el checklist de aceptación con evidencia por criterio.
- [ ] Confirmar publicación/PR de correcciones, main predeterminada y checks remotos; promover develop a main únicamente tras aceptación.
- [ ] Registrar aceptación de negocio en Review con quien representa al producto.

**Conclusión:** la base y los cuatro casos de integración están respaldados. La parte de integración, sistema, calidad y cierre asignada a Matías conserva faltantes verificables y dos defectos de UI/HTTP. No procede marcar T03/T24/T25/T29 ni el Sprint como terminados.
