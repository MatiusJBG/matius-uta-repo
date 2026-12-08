# Registro consolidado de las pruebas

| Prueba | Resultado o barrera principal | Evidencia |
|---|---|---|
| Teclado | Trampa de foco: 17-18 pulsaciones de Tab consecutivas mueven el foco por un menú de país que nunca se muestra; Esc no lo cierra (H01, H02) | `prueba_teclado.md`, `06-evidencias/02` a `05_*.jpg` |
| NVDA | El menú de país sí tiene nombres accesibles ("Argentina", "Brasil"...), pero NVDA solo los anuncia al pasar el mouse sobre cada enlace — navegando solo con Tab no se anuncian, dejando fuera al perfil de usuario más afectado (ciego, sin mouse) | `prueba_nvda.md` |
| Lighthouse | PageSpeed Insights (web): Accesibilidad 97/100, escritorio y móvil — contraste insuficiente en tarjetas de plan (H03). Lighthouse CLI (complementaria): 89/100 — mismo contraste + enlace sin nombre (H04) + zoom bloqueado (H08). Ver nota sobre por qué difieren los puntajes | `prueba_automatica_lighthouse.md`, `06-evidencias/13,14,15_pagespeed_*.jpg`, `lighthouse-accesibilidad-raw.json` |

**Barrera más importante en común:** el manejo del foco de teclado (H01/H02/H13) aparece tanto en la prueba manual con teclado como en la prueba con NVDA real — es el hallazgo con mayor prioridad de toda la evaluación (ver `05-zonas-calientes/zonas_calientes.md`).
