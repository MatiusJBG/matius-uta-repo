# Prueba con lector de pantalla (NVDA)

**Método:** navegación real en `https://www.claro.com.ec/personas/` con NVDA activo, sobre el encabezado y el selector de país (el mismo componente de los hallazgos H01/H02).

## Resultado

NVDA sí anuncia el nombre de cada uno de los 17 países del menú ("Argentina", "Brasil", "España"...) — es decir, los enlaces cuentan con un nombre accesible bien formado a nivel de código. Pero ese anuncio **solo ocurre al pasar el mouse sobre cada enlace**; navegando únicamente con **Tab** (la forma en que un usuario ciego que no usa mouse recorre la página) NVDA no da el mismo anuncio al llegar a esos enlaces.

Esto confirma, con una herramienta de asistencia real y no solo con inspección de código, lo que ya se había observado con el árbol de accesibilidad: el menú de país no está construido como un componente de menú accesible (sin `role="menu"` ni `aria-expanded`), por lo que el flujo de navegación estándar por teclado con lector de pantalla no expone su contenido de forma utilizable. Un usuario ciego que navega solo con teclado —el perfil más común entre usuarios de NVDA— no se entera de que esos 17 enlaces existen.

## Hallazgo derivado
Registrado como **H13** en la matriz integrada: con NVDA real, el menú de país no se anuncia durante la navegación por Tab, solo con rastreo de mouse. Severidad 4 (crítico), igual que H01, porque confirma con un método real que el perfil de usuario más afectado (ciego, solo teclado) no recibe ningún anuncio.

## Alcance de esta prueba
Esta verificación cubrió específicamente el menú de país (el componente de mayor prioridad de toda la evaluación). El campo de búsqueda sin etiqueta (`#searchInput`, hallazgo H06) queda pendiente de una prueba directa con NVDA — ver `checklist_pour.md`.
