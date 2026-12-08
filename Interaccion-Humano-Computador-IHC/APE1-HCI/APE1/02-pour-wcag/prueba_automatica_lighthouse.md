# Prueba automática — Lighthouse (accesibilidad)

## Prueba principal — PageSpeed Insights (pagespeed.web.dev)

Se analizó `https://www.claro.com.ec/personas/` directamente desde la página web de Google (https://pagespeed.web.dev/), que corre Lighthouse real sobre la URL sin necesidad de instalar nada. Se probó en las dos vistas que ofrece la herramienta:

| Vista | Rendimiento | Accesibilidad | Prácticas recomendadas | SEO |
|---|---|---|---|---|
| Escritorio | 82 | **97** | 81 | 92 |
| Móvil | — | **97** | — | — |

Capturas: `06-evidencias/13_pagespeed_resultado_escritorio.jpg`, `06-evidencias/15_pagespeed_resultado_movil.jpg`.

### Incidencia detectada
La única categoría marcada con advertencia (▲) fue **Contraste**: *"Los colores de fondo y de primer plano no tienen una relación de contraste adecuada"*. Al expandirla, PageSpeed Insights muestra capturas reales de cada elemento afectado — coincide con lo ya documentado en **H03**: las etiquetas `span.cardiPlanLabel` ("FULL CLARO") y los botones `<span>` "Ver Detalle" de las tarjetas de plan (`div.cardiPlan`). Captura: `06-evidencias/14_pagespeed_contraste_detalle.jpg`.

## Prueba complementaria — Lighthouse por línea de comandos

También se ejecutó `lighthouse https://www.claro.com.ec/personas/ --only-categories=accessibility` (Chromium headless) como verificación técnica adicional. Reporte crudo completo en `lighthouse-accesibilidad-raw.json`.

**Puntaje de esa corrida: 89/100.** Encontró las mismas incidencias de contraste (`cardiPlanLabel`, etc.) más otras dos que la corrida de PageSpeed Insights no marcó ese día:
- `link-name`: el enlace-imagen del banner "Todo se Conecta / 5G" (`a#C01-1-5g_`) sin nombre accesible → **H04**.
- `meta-viewport`: `maximum-scale=1` bloquea el zoom táctil → **H08**.

### Por qué los dos puntajes no coinciden (89 vs. 97)
No es un error: son dos corridas de Lighthouse independientes, en momentos distintos, sobre un sitio con contenido que cambia solo (el carrusel principal rota automáticamente). El comando por consola encontró el banner "5G" activo (de ahí el hallazgo de `link-name`); la corrida en PageSpeed Insights cayó con otro slide del carrusel activo, por lo que ese elemento específico no estaba en el DOM analizado en ese instante. Es la clase de variación esperable en un sitio con contenido dinámico: ningún puntaje automático aislado demuestra accesibilidad completa. Por eso ambos hallazgos (H04 y H08) se mantienen registrados en la matriz, ya que ambos son reales y reproducibles, solo que no aparecieron el mismo día en la misma herramienta.

## Limitación
Ninguna de las dos corridas de Lighthouse puede evaluar navegación real por teclado — ninguna detectó los hallazgos **H01** ni **H10** (los dos más graves de toda la evaluación, ambos encontrados con prueba manual de teclado) ni la experiencia real con lector de pantalla. Por eso esta prueba se complementa con `prueba_teclado.md` y `prueba_nvda.md`.

## Complemento recomendado
Se recomienda correr también **WAVE** (extensión de navegador, https://wave.webaim.org/extension/) sobre las mismas 3 pantallas como segundo comprobador, y agregar esa captura a esta carpeta: dos herramientas distintas rara vez marcan exactamente los mismos problemas, lo que aporta un contraste útil entre métodos.
