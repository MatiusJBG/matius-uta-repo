# Prueba manual con teclado

**Método:** navegación real en `https://www.claro.com.ec/personas/` usando solo Tab/Shift+Tab/Enter/Espacio/Esc (sin mouse), en una ventana de 1440×1000. Se registró `document.activeElement` tras cada `Tab` para tener evidencia exacta del elemento enfocado (no solo capturas de pantalla, que no bastan cuando el foco es invisible).

**Nota:** el orden exacto de tabulación depende del ancho de la ventana (a un ancho más angosto, algunos enlaces del encabezado no se renderizan y el conteo de Tabs cambia). Los números de esta tabla corresponden a la ventana de 1440×1000 usada para las capturas de `06-evidencias/`.

**Cómo leer las capturas 03 a 05:** el recuadro punteado rojo marca el lugar exacto donde debería aparecer el panel del menú de país (200×627px, confirmado con `getBoundingClientRect()`), del mismo tamaño y posición que se ve realmente abierto en `06-evidencias/00_referencia_menu_abierto_con_mouse.jpg` (capturada haciendo clic con el mouse en "Ecuador ▾"). En las capturas 03-05 ese mismo panel no aparece, aunque el foco de teclado esté técnicamente dentro de él — esa es la comparación que demuestra el hallazgo.

## Registro del recorrido

| # Tab | Elemento enfocado (real) | ¿Visible en pantalla? | Observación |
|---|---|---|---|
| 1 | `a#headerTopSegment-1_personas` ("Personas") | Sí — contorno azul visible (`06-evidencias/02_foco_visible_tab1_personas.jpg`) | Correcto |
| 2 | `a#headerTopSegment-2_negocios` ("Negocios") | Sí — contorno azul visible | Correcto |
| 3 | `a#headerTopSegment-3_empresas` ("Empresas") | Sí — contorno azul visible | Correcto |
| 4 | `a#hdToplinks-1_claro-musica` (**sin texto visible**) | No | Enlace enfocable sin nombre visible en pantalla; tampoco es parte del hallazgo del menú de país, pero es la misma familia de problema (contenido de un submenú que se expone al Tab sin abrirse) |
| 5 | `a#hdToplinks-2_claro-video` (**sin texto visible**) | No | Igual que el anterior |
| 6 | `a#flagList-1-argentina` ("Argentina") | **No** | Empieza el menú de país oculto — captura: `06-evidencias/03_foco_invisible_tab6_menu_pais_oculto.jpg` |
| 7-21 | `a#flagList-2-brasil` … `a#flagList-16-republicadominicana` (Brasil, España, Chile, Colombia, Costa Rica, Ecuador, El Salvador, Estados Unidos, Guatemala, Honduras, Nicaragua, Paraguay, Perú, Puerto Rico, República Dominicana) | **No**, ninguno de los 15 | 15 pulsaciones más, todas sin ningún indicio visual del foco |
| 22 | `a#flagList-17-uruguay` ("Uruguay") | **No** | 17º y último país del menú oculto — captura: `06-evidencias/04_foco_invisible_tab22_menu_pais_oculto.jpg` |
| — | Se presionó **Esc** aquí | — | El foco **no se movió** (siguió en "Uruguay"); Esc no cierra nada — captura: `06-evidencias/05_esc_no_cierra_menu.jpg` |
| 23 | Enlace sin `id` ni texto | No | Otro enlace enfocable sin nombre |
| 24 | `a#mainMenu-1_servicios` ("Servicios") | Sí (botón del mega-menú) | Correcto |
| 25 | `a#subMenu-1_servicios-moviles` ("Servicios Móviles") | **No** | El contenido del mega-menú "Servicios" también se expone al Tab sin abrirse visualmente — mismo patrón de falla que el menú de país, en un componente distinto |

## Hallazgos derivados
- **H01 (crítico, severidad 4):** el menú de país (17 enlaces, Tabs 6 a 22) captura el foco durante 17 pulsaciones consecutivas sin ningún indicio visual. Un usuario que navega solo con teclado pierde por completo la referencia de dónde está.
- **H02 (grave, severidad 3):** `Esc` no cierra el menú ni devuelve el foco a un punto conocido.
- **Observación adicional (no incluida como hallazgo separado en la matriz por alcance de tiempo, mencionada aquí para que el Auditor de accesibilidad la retome si hay tiempo):** el mismo patrón — contenido de un submenú alcanzable por Tab sin abrirse visualmente — se repite en los enlaces "Claro Música"/"Claro Video" (Tabs 4-5, sin texto visible) y en el submenú de "Servicios" (Tab 25). Sugiere que el problema de H01 no es un caso aislado sino un patrón repetido en varios menús del sitio.

## Prueba adicional: mega-menú "Servicios"

Como el mega-menú "Servicios" es una de las 3 pantallas definidas en `00-planificacion/ficha_alcance.md`, se probó por separado con el mismo método (foco real + capturas) en vez de solo describirlo visualmente.

**Referencia (cómo se ve con mouse):** al pasar el mouse sobre "Servicios" el panel se abre mostrando 4 categorías con sus enlaces (Servicios Móviles, Servicios Hogar, Internet de las Cosas, Entretenimiento, Promociones) — `06-evidencias/09_servicios_referencia_abierto_con_mouse.jpg`.

**Con teclado:**
- El disparador `a#mainMenu-1_servicios` no tiene `aria-expanded` ni `aria-haspopup` — un lector de pantalla no puede saber que es un botón de menú desplegable.
- Al llegar a él con Tab (Tab 24) y seguir a "Servicios Móviles" (Tab 25, primer ítem del submenú), el panel **nunca se abre visualmente** — la pantalla se ve igual que antes de tabular, igual que con el menú de país. Captura: `06-evidencias/10_servicios_invisible_con_teclado.jpg`.
- Al presionar **Enter** sobre el disparador (con foco en Tab 24), el menú **tampoco se abre**: el navegador sigue el enlace y navega directo a otra página ("Postpago"), sacando al usuario del flujo de navegación en vez de mostrarle las opciones. Captura: `06-evidencias/11_servicios_enter_navega_en_vez_de_abrir.jpg`.

**Conclusión:** un usuario que navega solo con teclado no tiene ninguna forma legítima de ver ni usar el contenido del mega-menú "Servicios" — o tabula a ciegas por enlaces invisibles, o presiona Enter y termina en una página distinta a la que buscaba. Registrado como **H10** en la matriz integrada.

**Verificaciones adicionales sobre el mismo componente:**
- **"Tienda" comparte el mismo patrón** (mismo componente de mega-menú): también se abre solo con hover de mouse — `06-evidencias/12_tienda_mismo_patron_hover.jpg`. No se repitió la prueba de teclado completa por ser el mismo código, pero confirma que H10 no es un caso aislado sino un problema del componente de mega-menú que se reutiliza en al menos 2 de los 3 menús principales.
- **Con mouse, si funciona bien:** se probó deliberadamente si el menú se cierra antes de poder hacer clic en un ítem (un problema común en menús por hover, el "gap" entre el disparador y el panel). No ocurrió: se pudo mover el mouse desde "Servicios" hasta "Prepago" y hacer clic sin que el panel se cerrara antes de tiempo. Se registra como punto que sí cumple, para no reportar solo lo negativo.
- **Contraste del texto del menú (WCAG 1.4.3):** el texto usa blanco al 80% de opacidad sobre un fondo rojo en degradado. Se midieron los colores reales de la captura y se calculó el contraste real (fórmula de luminancia relativa de WCAG): entre **4.3:1** (zona más oscura del degradado, cerca de "Servicios") y **4.89:1** (zona más clara). El mínimo exigido es 4.5:1, así que el texto que cae en la mitad más oscura del degradado no cumple. Registrado como **H11**.
- **Íconos decorativos sin `aria-hidden`:** los 11 íconos de categoría (`<i class="ico-*">`, ej. `ico-smartphone` junto a "Servicios Móviles") en los menús Servicios y Tienda no tienen `aria-hidden="true"`, por lo que un lector de pantalla podría anunciarlos de forma confusa o vacía. Registrado como **H12**.

## Resultado de T2 (tarea "navegar solo con teclado hasta el buscador")
Con este comportamiento, T2 exige al menos 22 pulsaciones de Tab solo para pasar el menú de país, más las que falten para llegar al ícono de búsqueda — la mayoría de ellas sin ninguna referencia visual. Ver el registro de la medición formal con 3 participantes en `03-mediciones/mediciones_tareas.md`.
