## Qué cambia

Exige comprobación de **pertenencia** (no solo de rol) en los endpoints que el inventario E3-01 marcó sin ella: `PATCH /hour-logs/:id/review` pasa a rechazar con **403** a cualquier tutor que no sea el asignado al placement, y se aplica el mismo criterio a `GET /offers/:offerId/applications`, `PATCH /applications/:id/decide`, `POST /offers`, `PATCH /offers/:id/publish`, `PATCH /offers/:id/close` y `GET /offers/:id` (borradores).

La regla vive en **un único helper reutilizable** (`src/common/ownership.ts`: `assertOwnership`, `assertCompanyScope`, `assertOfferScope`) que usan los dos servicios; no hay comparaciones empresa↔oferta duplicadas ni guards redundantes con el bypass de coordinación.

## Por qué

`PATCH /hour-logs/:id/review` solo exigía rol `TUTOR`, así que **cualquier tutor podía aprobar o rechazar horas de una práctica que no supervisa**: el `curl` del hallazgo 1 de `docs/inventario-acceso.md` (E3-01) devolvía `HTTP 200` y dejaba la hora `APPROVED` con el `reviewedById` del tutor equivocado. Eso vacía de sentido el acta de acreditación.

El mismo patrón (guard de rol sin chequeo de pertenencia) estaba en otros cuatro hallazgos del inventario, así que el arreglo se aplica de forma consistente:

| Hallazgo | Endpoint(s) | Antes | Ahora |
|---|---|---|---|
| 1 | `PATCH /hour-logs/:id/review` | 200 a cualquier tutor | 403 si no es el tutor asignado |
| 2 | `GET /offers/:offerId/applications` | 200 a cualquier empresa | 403 si la oferta no es de su empresa |
| 3 | `PATCH /applications/:id/decide` | 200 a cualquier empresa | 403 si la oferta no es de su empresa |
| 4 | `POST /offers`, `PATCH /offers/:id/publish`, `PATCH /offers/:id/close` | 200/201 suplantando a otra empresa | 403 |
| 5 | `GET /offers/:id` | 200 viendo borradores ajenos | 403 si el borrador no es de su empresa |

Closes los hallazgos 1–5 de `docs/inventario-acceso.md` (E3-01). *(Si esta tarea tiene un issue propio, reemplazar por `Closes #NN`.)*

La coordinación **conserva sus permisos**: es el único rol global del dominio, así que `assertOwnership` la deja pasar siempre, y los `@Roles(...)` de cada endpoint no se modifican.

## Deuda técnica

- [ ] Este PR **paga** deuda de `KNOWN_ISSUES.md` (indica cuál, ver KNOWN_ISSUES.md)
- [x] Este PR **no toca** deuda existente
- [ ] Este PR **introduce** deuda a propósito (justifícala)

No paga ni introduce deuda de `KNOWN_ISSUES.md`. Aclaraciones de transparencia:

- **D-02** (`HourLogService` god service) se mantiene: el chequeo nuevo vive donde ya vivía `assertPlacementAccess`. No se aprovechó para separar el servicio.
- **D-04** (`listByOffer` con N+1) sigue igual: el PR solo añade la comprobación de dueño antes de listar, no optimiza la consulta.

## Cómo probarlo

```bash
git fetch origin
git checkout fix/E3-01-pertenencia-revision-horas

pnpm install
docker compose up -d
pnpm db:deploy
pnpm db:seed
pnpm test        # specs nuevos: hour-log.service.spec, offer.service.spec, application.service.spec, common/ownership.spec

# con el backend arriba (pnpm dev):
T1=$(curl -s -X POST http://localhost:3000/api/auth/login -H 'Content-Type: application/json' \
  -d '{"email":"tutor1@miyura.com","password":"yura1234"}' | jq -r .accessToken)
T0=$(curl -s -X POST http://localhost:3000/api/auth/login -H 'Content-Type: application/json' \
  -d '{"email":"tutor0@miyura.com","password":"yura1234"}' | jq -r .accessToken)

# 1) DENEGADO — antes 200, ahora debe ser 403 (hour-log 16 = placement 1, tutorizado por tutor0)
curl -i -X PATCH http://localhost:3000/api/hour-logs/16/review \
  -H "Authorization: Bearer $T1" -H 'Content-Type: application/json' \
  -d '{"status":"APPROVED"}'

# 2) PERMITIDO — el tutor asignado sigue pudiendo (200)
curl -i -X PATCH http://localhost:3000/api/hour-logs/16/review \
  -H "Authorization: Bearer $T0" -H 'Content-Type: application/json' \
  -d '{"status":"APPROVED"}'

# 3) Mismo criterio en los otros hallazgos (antes 200, ahora 403)
E1=$(curl -s -X POST http://localhost:3000/api/auth/login -H 'Content-Type: application/json' \
  -d '{"email":"empresa1@miyura.com","password":"yura1234"}' | jq -r .accessToken)
curl -i http://localhost:3000/api/offers/1/applications -H "Authorization: Bearer $E1"   # oferta de empresa0
```

Los ids (`hour-log 16`, `offer 1`) son los del seed usados en el inventario; si tu base ya se movió, elige cualquier hora `SUBMITTED` de un placement cuyo `tutorId` sea otro.

## Checklist

- [ ] Los tests pasan en local (`pnpm test`)
- [x] Agregué tests para el comportamiento nuevo
- [x] El PR apunta a `develop`, no a `main`
- [x] El PR tiene menos de 400 líneas de diff *(10 archivos, +331/−46 = 377)*

> Nota del autor: no pude ejecutar la suite Vitest en mi entorno de trabajo (bloqueo de proceso del sandbox al cargar la config con esbuild). Verifiqué `tsc --noEmit`, `tsc -p tsconfig.build.json`, ESLint sin hallazgos nuevos, jscpd sin clones nuevos (0.75% de duplicación, toda preexistente en `hour-log`/`evaluation`) y aserciones de comportamiento contra el código compilado (403 del tutor ajeno al aprobar y rechazar, 403 de empresa ajena, 404 de oferta inexistente, y los casos permitidos del tutor asignado y de coordinación). Conviene correr `pnpm test` antes del merge.
