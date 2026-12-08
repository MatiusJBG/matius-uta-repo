## Qué cambia

Reescribe `calculateAccreditationStatus` como una **tabla ordenada de reglas legibles**, sin cambiar el comportamiento, y da por pagada la deuda **D-05**.

## Por qué

`src/placement/accreditation.ts` tenía la normativa de acreditación dentro de seis niveles de `if` anidados: complejidad ciclomática **17** (umbral 10) y cognitiva **84** (umbral 15). ESLint marcaba la función con 6 problemas (complejidad, complejidad cognitiva, tres asignaciones redundantes y un dead-store). Cambiar una regla obligaba a leer la función entera y a razonar sobre el anidamiento, y añadir una regla empeoraba las dos cosas.

Depende de **E5-01**: la red de caracterización de `accreditation.spec.ts` (40 pruebas) es lo que permite reescribir sin miedo. Closes E5-02.

## La estructura elegida: tabla de decisión ordenada

Las reglas son **datos**, no ramas de código. Cada regla declara cuatro cosas y el motor no conoce ninguna en particular:

```ts
{
  id: 'falta-seguro',
  summary: 'Sin seguro validado no se acredita, y se avisa de las horas que siguen sin revisar.',
  appliesWhen: (input) => !input.hasInsurance,
  decide: (input) => ({
    level: 'NO_ACREDITADO',
    reasons: ['falta seguro', ...pendingHours(input, 'horas pendientes de aprobación')],
  }),
},
```

El motor completo son tres líneas: busca la primera regla que aplica y esa decide; si ninguna aplica, el expediente está completo y se acredita.

```ts
const rule = ACCREDITATION_RULES.find((candidate) => candidate.appliesWhen(input))
const decision = rule ? rule.decide(input) : NO_OBSERVATIONS
```

### Por qué esta forma y no otra

| Alternativa | Por qué se descartó |
|---|---|
| Cláusulas de guarda tempranas (`if (...) return ...`) | Bajan el anidamiento, pero **no** la complejidad ciclomática: cada `if` sigue contando (≈17), así que el linter seguiría marcándola. Y añadir una regla sigue siendo editar la misma función. |
| Una función por regla llamada en cadena | Cada regla queda aislada, pero la **prioridad** —que es la normativa de verdad— se pierde en el orden de las llamadas: nadie ve de un vistazo qué regla gana a cuál. |
| **Tabla de decisión ordenada** (elegida) | El orden *es* la prioridad y se lee de arriba abajo; cada regla se entiende sola (`summary`); el motor ignora las reglas concretas; añadir una es insertar un objeto en su posición sin tocar las demás. |

La tabla está documentada en el propio archivo: qué es, que el orden es la prioridad y cómo se añade o se ajusta una regla.

## Criterio central: la red de E5-01 queda intacta

- `git diff origin/develop...HEAD -- src/placement/accreditation.spec.ts` → **vacío** (0 líneas).
- Las **40 pruebas** de caracterización pasan sin modificarlas.
- El spec nuevo (`accreditation.rules.spec.ts`, 4 pruebas) fija el **contrato de la tabla** (ids únicos, resumen por regla, motor que decide con la primera regla), no comportamiento nuevo duplicado.

## Medido

| Métrica | Antes (`develop`) | Después (rama) |
|---|---|---|
| Violaciones de ESLint en el repo | 7 (6 errores + 1 warning) | **1** (preexistente, ajena: `hour-log.report.service.ts:94`) |
| De ellas, en `calculateAccreditationStatus` | 6 | **0** |
| `complexity` (umbral 10) | 17 | **no se reporta** |
| `sonarjs/cognitive-complexity` (umbral 15) | 84 | **no se reporta** |
| Líneas del archivo | 102 | 173 |
| Cobertura de `accreditation.ts` (líneas/ramas/funciones) | 100 % | **100 %** |
| Tests del repo | 151 | **155** (40 de E5-01 + 4 nuevas) |

`pnpm typecheck`, `pnpm build` y `pnpm test:cov`: limpios. `pnpm dup` sigue con el único clon preexistente (`evaluation.service.ts` ↔ `hour-log.service.ts`), sin relación con este PR.

Diff: **3 archivos, +209 / −70** (285 líneas).

## Deuda técnica

- [x] Este PR **paga** deuda de `KNOWN_ISSUES.md`: **D-05**
- [ ] Este PR **no toca** deuda existente
- [ ] Este PR **introduce** deuda a propósito (justifícala)

D-05 queda marcada como resuelta en `KNOWN_ISSUES.md`, con el mismo estilo que D-06 (resumen del diagnóstico original + qué se hizo).

## Cómo probarlo

```bash
git fetch origin
git checkout feat/E5-02-reglas-acreditacion-legible
pnpm install

pnpm test        # 155 tests; los 40 de E5-01 verdes
pnpm lint        # el archivo ya no aparece por complejidad
git diff origin/develop -- src/placement/accreditation.spec.ts   # sin salida: spec intacto
```

Para ver el "antes": `git show origin/develop:src/placement/accreditation.ts` y `pnpm lint` en `develop`.

## Checklist

- [x] Los tests pasan en local (`pnpm test`)
- [x] Agregué tests para el comportamiento nuevo *(la red de E5-01 queda intacta; el spec nuevo fija el contrato de la tabla)*
- [x] El PR apunta a `develop`, no a `main`
- [x] El PR tiene menos de 400 líneas de diff (285 líneas, 3 archivos)
