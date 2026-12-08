## Qué cambia

Añade un **spike que reproduce de forma determinista el sobrecupo** (dos aceptaciones simultáneas sobre una oferta con una sola plaza libre) más el reporte que señala la ventana exacta entre la lectura de cupos y la escritura de la aceptación.

## Por qué

Cierra la subtarea **G2-18**. La verificación de cupos lee cuántas postulaciones hay aceptadas y compara contra el total; entre esa lectura y la escritura hay una ventana:

- `src/application/application.service.ts:62` → lee cuántas aceptadas hay (`acceptedCount`)
- `src/application/application.service.ts:63` → compara contra `offer.seats`
- `src/application/application.service.ts:66` → recién ahí escribe la aceptación
- `src/offer/offer.service.ts:77-81` → el `SELECT` que cuenta las aceptadas

No hay transacción, ni bloqueo de la fila de la oferta, ni restricción única en base, ni `UPDATE` condicional. Dos peticiones que coincidan en esa ventana leen las dos `accepted = 0` con `seats = 1`, las dos pasan el `if` de la 63 y las dos ejecutan el `update` de la 66. Hasta ahora el equipo solo podía intuirlo leyendo el código; con esto lo provoca a voluntad y con evidencia.

**Este PR no arregla el bug**: el arreglo (transacción con bloqueo, restricción única o `UPDATE` condicional) es otra tarea. El caso invariante queda marcado `it.fails` a propósito, para que el arreglo solo tenga que quitarle el `.fails`.

Closes G2-18 *(si la subtarea tiene issue propio, reemplazar por `Closes #NN`)*.

## Deuda técnica

- [ ] Este PR **paga** deuda de `KNOWN_ISSUES.md` (indica cuál, ver KNOWN_ISSUES.md)
- [x] Este PR **no toca** deuda existente
- [ ] Este PR **introduce** deuda a propósito (justifícala)

No modifica ningún servicio: solo añade un spec y un documento, así que no paga ni introduce deuda de `KNOWN_ISSUES.md`. Matiz: expone una condición de carrera que **no** está listada allí; conviene registrarla como `D-xx` al priorizar el arreglo.

## Cómo probarlo

```bash
git fetch origin
git checkout spike/G2-18-dos-aceptaciones-simultaneas
pnpm install

pnpm test -- oversubscription     # solo el spike
pnpm test                        # suite completa
```

Resumen esperado:

```
✓ Spike sobrecupo (G2-18) > (control) en secuencia la segunda aceptación sí se rechaza: el chequeo existe
✓ Spike sobrecupo (G2-18) > (bug) deja 2 aceptadas en una oferta de 1 plaza: ambas peticiones pasan
✓ Spike sobrecupo (G2-18) > (invariante) solo una debería aceptarse y la otra rechazarse (expected to fail)
```

Los tres casos son deterministas: una **barrera de dos** hace que las dos lecturas de `count` terminen antes de que ninguna escriba, así que el entrelazado no depende del scheduler ni de repetir el test. Evidencia local: 25/25 corridas terminaron con 2 aceptadas sobre 1 plaza, y el caso control rechaza la segunda con `400 'la oferta ya no tiene cupos'`.

Si quieres verlo contra la base de datos real, alterna en `HourLogsPage`/Postman dos `PATCH /applications/:id/decide` con `{"status":"ACCEPTED"}` lanzados a la vez sobre una oferta de 1 plaza con 2 postulaciones `SUBMITTED`.

## Checklist

- [ ] Los tests pasan en local (`pnpm test`)
- [x] Agregué tests para el comportamiento nuevo
- [x] El PR apunta a `develop`, no a `main`
- [x] El PR tiene menos de 400 líneas de diff *(2 archivos, +253)*

> Nota del autor: no pude ejecutar Vitest en mi entorno de trabajo (bloqueo del sandbox al cargar la config con esbuild). Verifiqué `tsc --noEmit` (exit 0), ESLint sin hallazgos, jscpd sin clones nuevos y la lógica del entrelazado contra el código compilado (caso control OK y 25/25 corridas con sobrecupo). Conviene correr `pnpm test` antes del merge.
