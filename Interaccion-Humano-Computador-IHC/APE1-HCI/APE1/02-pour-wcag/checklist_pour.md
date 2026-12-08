# Evaluación de accesibilidad con POUR

Revisión inicial (no auditoría completa de conformidad), con controles mínimos verificados de forma real sobre `https://www.claro.com.ec/personas/` mediante inspección del DOM, estilos computados y navegación real por teclado. ✅ = cumple, ❌ = no cumple (con hallazgo ID), ⏳ = pendiente de verificar por el equipo (requiere prueba manual adicional que no se pudo automatizar).

## Perceptible
- ❌ Contraste mínimo 4.5:1 / 3:1 (WCAG 1.4.3) — **H03**: 4 elementos con contraste insuficiente detectados por Lighthouse (etiquetas de plan en el carrusel `cardiPlanLabel` y texto del banner `c06SldText`). Ver `lighthouse-accesibilidad-raw.json`. **H11**: el texto de los mega-menús Servicios/Tienda (blanco 80% opacidad sobre fondo en degradado) mide entre 4.3:1 y 4.89:1 según la zona — no cumple en la mitad más oscura del degradado (medido por muestreo de píxeles, ver `prueba_teclado.md`).
- ❌ Imágenes informativas con alternativa textual (WCAG 1.1.1) — **H05**: 30 de 70 imágenes (43%) sin atributo `alt` en la página de inicio.
- ✅ Información y relaciones no dependen solo de la presentación visual (WCAG 1.3.1) — la jerarquía de encabezados es coherente (`H1: 5G` → `H2` de secciones → `H3` de tarjetas), sin saltos de nivel detectados en los primeros 15 encabezados.
- ⏳ Información que no dependa solo del color para comunicar error (WCAG 1.4.1) — no se pudo provocar un error real de formulario en esta fase (el campo de teléfono no tiene validación visible sin enviar datos). Queda pendiente una prueba que sí provoque un error real.
- ❌ Contenido utilizable al aplicar zoom — **H08**: el `<meta name="viewport">` incluye `maximum-scale=1`, lo que bloquea el zoom táctil (evidencia real, Lighthouse `meta-viewport`).

## Operable
- ❌ Todas las funciones disponibles por teclado (WCAG 2.1.1) — el buscador sí es alcanzable, pero el recorrido pasa obligatoriamente por un submenú oculto (H01). El mega-menú "Servicios" es aún más grave: solo se abre con hover de mouse; con teclado nunca se abre, y `Enter` sobre el disparador navega a otra página en vez de desplegarlo — sus opciones son completamente inalcanzables por teclado de forma legítima (**H10**, `02-pour-wcag/prueba_teclado.md`).
- ❌ Ausencia de trampas de teclado (WCAG 2.1.2) — **H01 + H02**: desde el selector "Personas", 18 pulsaciones de Tab consecutivas mueven el foco por una lista de 17 enlaces de país (`Argentina`… `Uruguay`) que **nunca se muestra visualmente**, y `Escape` no cierra el menú ni devuelve el foco. Ver `prueba_teclado.md` para el registro completo.
- ❌ Orden lógico con Tab/Shift+Tab — mismo hallazgo H01: el orden técnico existe, pero no corresponde a nada visible en pantalla, por lo que es ilógico para un usuario vidente.
- ❌ Foco de teclado visible (WCAG 2.4.7 / 2.4.11) — confirmado con capturas: los primeros 3 Tabs muestran contorno azul sobre "Personas"/"Negocios"/"Empresas" (`06-evidencias/02_...jpg`), pero los Tabs 6 a 22 (17 pulsaciones seguidas, el menú de país) no muestran ningún indicador visible en pantalla (`06-evidencias/03_...jpg`, `06-evidencias/04_...jpg` — comparar con el panel real abierto en `06-evidencias/00_referencia_menu_abierto_con_mouse.jpg`), y ni siquiera `Esc` restaura la referencia (`06-evidencias/05_esc_no_cierra_menu.jpg`), porque el foco está en enlaces ocultos.
- ❌ Menús/ventanas cerrables con Enter/Espacio/flechas/Esc — **H02**, Esc no cierra el submenú de país.

## Comprensible
- ✅ Idioma de la página identificado (WCAG 3.1.1) — `<html lang="es">` confirmado por inspección real del DOM.
- ✅ Navegación y componentes consistentes (WCAG 3.2.3) — mismo encabezado y estructura de menú en las 3 pantallas evaluadas.
- ❌ Formularios con etiquetas e instrucciones identificables (WCAG 3.3.2) — **H06**: el campo de búsqueda (`#searchInput`) y el campo de teléfono (`#localTelefono`) no tienen `label`, `aria-label` ni `placeholder` accesible; el par de radios "contrato" no tiene `fieldset/legend`.
- ⏳ Errores identificados con texto y no solo con color (WCAG 3.3.1) — pendiente, requiere provocar un error real de envío (ver nota en 6.1).
- ⏳ Sugerencias concretas para corregir datos (WCAG 3.3.3) — pendiente, mismo motivo.

## Robusto
- ❌ Botones/enlaces/controles con nombre, función y estado reconocibles (WCAG 4.1.2) — **H04** (enlace del banner 5G sin nombre), **H09** (2 de 42 botones sin nombre accesible) y **H12** (11 íconos decorativos de categoría en los mega-menús sin `aria-hidden="true"`).
- ❌ Formularios y controles interpretables con NVDA — confirmado con NVDA real: el menú de país no se anuncia navegando por Tab, solo con mouse (**H13**, `prueba_nvda.md`). El campo de búsqueda sin etiqueta (H06) queda pendiente de una prueba directa con NVDA.
- ⏳ Mensajes dinámicos anunciados sin mover el foco (WCAG 4.1.3) — no se pudo probar sin una acción que dispare un mensaje dinámico real (ej. agregar al carrito); queda pendiente.
- ✅ Funcionamiento básico consistente en el navegador probado (Chromium, escritorio) — no se detectaron errores de renderizado ni de consola bloqueantes durante la evaluación.

## Resumen
De 19 controles mínimos: **11 no cumplen** (con hallazgo documentado y trazable a H01–H13), **4 cumplen**, **4 quedan pendientes** de una prueba que requiere provocar un error real de formulario o un mensaje dinámico. No se generó un error real con datos de cliente para completarlos en esta fase, ya que no corresponde usar datos de cliente reales en una evaluación de este tipo; se completarán en una sesión presencial de prueba.
