## Qué cambia

Añade el índice `(placementId, date)` a `hour_logs` **mediante una migración de Prisma**, para que el libro de horas deje de recorrer la tabla entera al listarlo.

## Por qué

La consulta que lista las horas de una práctica filtra por `placementId` y ordena por `date`:

```ts
// src/hour-log/hour-log.service.ts:81-87
listForPlacement(placementId: number) {
  return this.prisma.hourLog.findMany({
    where: { placementId, deletedAt: null },
    orderBy: { date: 'desc' },
  })
}
```

`HourLog` solo tenía `@@index([updatedAt, id])` (para el sync) y su PK; **la clave foránea no crea índice** en PostgreSQL, así que el plan recorría las 4.000 filas del entorno de pruebas y descartaba 3.980. Closes G2-21.

### Plan de ejecución ANTES (recorrido secuencial)

```
Sort  (cost=114.43..114.48 rows=20 width=28) (actual time=0.587..0.597 rows=20 loops=1)
  Sort Key: date DESC
  Sort Method: quicksort  Memory: 17kB
  Buffers: shared hit=64
  ->  Seq Scan on hour_logs  (cost=0.00..114.00 rows=20 width=28) (actual time=0.033..0.542 rows=20)
        Filter: (("deletedAt" IS NULL) AND ("placementId" = 1))
        Rows Removed by Filter: 3980
        Buffers: shared hit=64
Planning Time: 0.144 ms
Execution Time: 0.668 ms
```

Tiempos de pared (5 corridas): `2.115  1.281  1.099  0.988  1.089 ms`

### Plan de ejecución DESPUÉS (usa el índice)

```
Sort  (cost=48.48..48.53 rows=20 width=28) (actual time=0.097..0.105 rows=20 loops=1)
  Sort Key: date DESC
  Buffers: shared hit=20 read=2
  ->  Bitmap Heap Scan on hour_logs  (cost=4.44..48.05 rows=20 width=28) (actual time=0.040..0.069 rows=20)
        Recheck Cond: ("placementId" = 1)
        Filter: ("deletedAt" IS NULL)
        Heap Blocks: exact=20
        Buffers: shared hit=20 read=2
        ->  Bitmap Index Scan on "hour_logs_placementId_date_idx"  (cost=0.00..4.43 rows=20)
              Index Cond: ("placementId" = 1)
              Index Searches: 1
Planning Time: 0.266 ms
Execution Time: 0.132 ms
```

Tiempos de pared (5 corridas): `0.725  0.548  0.482  0.483  0.786 ms`

### Mejora medida

| Métrica | Antes | Después |
|---|---|---|
| Nodo de acceso | `Seq Scan` (4.000 filas recorridas) | `Bitmap Index Scan` sobre `hour_logs_placementId_date_idx` |
| `Rows Removed by Filter` | 3.980 | 0 |
| `Execution Time` | 0.668 ms | **0.132 ms (≈5×)** |
| Buffers | 64 | 22 |
| Tiempo de pared | ≈1,0–2,1 ms | **≈0,48–0,79 ms (≈2×)** |

Detalle completo y comandos de reproducción en [`docs/g2-21-indice-libro-horas.md`](docs/g2-21-indice-libro-horas.md).

## Deuda técnica

- [ ] Este PR **paga** deuda de `KNOWN_ISSUES.md` (indica cuál, ver KNOWN_ISSUES.md)
- [x] Este PR **no toca** deuda existente
- [ ] Este PR **introduce** deuda a propósito (justifícala)

No hay un `D-xx` para este caso; es una mejora de rendimiento nueva. No modifica lógica de aplicación: solo el esquema y una migración.

## Cómo probarlo

```bash
git fetch origin
git checkout fix/G2-21-indice-libro-horas

docker compose up -d
pnpm install
pnpm db:deploy      # aplica 20261014000000_add_hourlog_placement_date_index
pnpm db:seed        # 4.000 hour_logs en 200 placements

# ANTES: quitar el índice y capturar el plan
psql "$DATABASE_URL" -c 'DROP INDEX "hour_logs_placementId_date_idx";'
psql "$DATABASE_URL" -c 'EXPLAIN (ANALYZE, BUFFERS) SELECT id, "placementId", date, hours, status
  FROM hour_logs WHERE "placementId" = 1 AND "deletedAt" IS NULL ORDER BY date DESC;'
# -> Seq Scan on hour_logs, Rows Removed by Filter: 3980

# DESPUÉS: volver a aplicar la migración
pnpm db:deploy
psql "$DATABASE_URL" -c 'EXPLAIN (ANALYZE, BUFFERS) SELECT id, "placementId", date, hours, status
  FROM hour_logs WHERE "placementId" = 1 AND "deletedAt" IS NULL ORDER BY date DESC;'
# -> Bitmap Index Scan on "hour_logs_placementId_date_idx"

pnpm test
```

> Nota sobre la medición: los planes de este PR se tomaron sobre un PostgreSQL real (PGlite 0.5.9 / Postgres 17 WASM) aplicando **las migraciones del repo** y sembrando los 4.000 registros, porque en el entorno del agente Docker no arranca (WSL da `E_ACCESSDENIED`). Es el mismo motor y planificador; los comandos de arriba reproducen la comparación en el Postgres de `docker-compose`.

## Checklist

- [ ] Los tests pasan en local (`pnpm test`)
- [ ] Agregué tests para el comportamiento nuevo *(no aplica: es esquema + migración, sin cambio de lógica)*
- [x] El PR apunta a `develop`, no a `main`
- [x] El PR tiene menos de 400 líneas de diff *(3 archivos, +121)*

> Nota del autor: no pude ejecutar Vitest en mi entorno (bloqueo del sandbox al cargar la config con esbuild). Sí verifiqué `prisma validate` (esquema válido), `tsc --noEmit` (exit 0) y que la migración del repo crea el índice y el plan lo usa. Conviene correr `pnpm test` antes del merge.
