# Ola 2 · Subagente W3 — `Routes, Planning & Route Operations Implementer`

Lee PRIMERO y en su totalidad: `C:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\.orchestrator\00-COMMON.md`

## Alcance de archivos (EXCLUSIVO)

Puedes crear/modificar **únicamente** archivos bajo:

`...\GPIS-proyecto-final-ultima-milla-frontend\src\features\routes\`

(Esa carpeta aún no existe: créala completa.) Nada de `src/shared/**`, `src/bootstrap/**`, otras features, ni configuración. Otros 3 subagentes trabajan en paralelo.

Puedes **leer** (no modificar) otras features ya existentes como referencia de estilo:
- `src/features/zones/domain/zone.ts` (tipo `Zone`)
- `src/features/orders/**` (tipo `Order`, `OrderStatus`, `useAsyncList.ts`, `response.ts`)
- `src/shared/ui/**` (componentes compartidos)
- `src/shared/infrastructure/http/httpClient.ts`

## Objetivo

Implementar la feature `routes` completa (Clean Architecture) que consume los 7 endpoints de Planificación y Operaciones de Ruta, con una vista de administración rica (planificación, listado/filtros, detalle, reordenamiento, cancelación, reubicación de paradas e inserción de pedido tardío).

## Archivos a crear

```
src/features/routes/index.ts
src/features/routes/domain/index.ts
src/features/routes/domain/route.ts
src/features/routes/domain/routeGateway.ts
src/features/routes/application/index.ts
src/features/routes/application/routeUseCases.ts
src/features/routes/infrastructure/http/index.ts
src/features/routes/infrastructure/http/response.ts
src/features/routes/infrastructure/http/httpRouteGateway.ts
src/features/routes/presentation/index.ts
src/features/routes/presentation/hooks/useRoutes.ts
src/features/routes/presentation/components/RouteManagementView.tsx
src/features/routes/presentation/styles/routes.css
```

Puedes añadir componentes auxiliares dentro de `presentation/components/` si superan ~250 líneas por archivo (p. ej. `RoutePlannerCard.tsx`, `RouteFilters.tsx`, `RouteDetailPanel.tsx`, `LateOrderPlacementCard.tsx`). En ese caso expórtalos también en `presentation/index.ts` sólo si no colisionan de nombres.

## `domain/route.ts`

Tipos y validadores puros (cero React/DOM/http):

```ts
export type RouteStatus = 'planificada' | 'asignada' | 'en_curso' | 'completada' | 'cancelada';
export type StopOrderStatus = 'asignado_a_ruta' | 'recogido' | 'en_camino' | 'entregado';

export interface RouteSummary {
  id: string; zoneId: string; serviceDate: string; capacityLimit: number;
  status: RouteStatus; courierId: string | null; occupiedSlots: number;
}
export interface RouteStop {
  orderId: string; position: number; deliveryAddress: string; deliveryDate: string;
  deliveryTime: string; status: StopOrderStatus;
}
export interface RouteDetail extends RouteSummary { stops: RouteStop[]; }

export interface RouteFilters {
  serviceDate?: string | undefined;
  zoneId?: string | undefined;
  limit?: number | undefined;
  offset?: number | undefined;
}
export interface PlanRoutesInput { serviceDate: string; capacityLimit: number; idempotencyKey?: string | undefined; }
export interface PlanRoutesResult { serviceDate: string; routeIds: string[]; }
export interface ReorderStopsInput { routeId: string; orderIds: string[]; }
export interface ReorderStopsResult { routeId: string; orderIds: string[]; }
export interface MoveOrderInput { orderId: string; destinationRouteId: string; }
export interface MoveOrderResult { orderId: string; routeId: string; }
export interface CancelRouteResult { routeId: string; status: 'cancelada'; }
export interface LateOrderPlacementInput { orderId: string; capacityLimit: number; idempotencyKey?: string | undefined; }
export type LateOrderPlacementResult =
  | { orderId: string; status: 'asignado_a_ruta'; routeId: string }
  | { orderId: string; status: 'pendiente'; reason: 'NO_AVAILABLE_COURIER' };
```

Validadores puros que devuelven un objeto `{ isValid: boolean; errors: Record<string, string> }` (los mensajes en español):
- `validatePlanRoutesInput(input)`: `serviceDate` `YYYY-MM-DD` válida (no estrictamente futura en el cliente; el backend la valida), `capacityLimit` entero `>= 1` y `<= 2147483647`.
- `validateReorderStopsInput(input)`: `routeId` UUID, `orderIds` arreglo no vacío de UUIDs sin duplicados.
- `validateMoveOrderInput(input)`: `orderId` y `destinationRouteId` UUID.
- `validateLateOrderPlacementInput(input)`: `orderId` UUID, `capacityLimit` entero positivo.
- Utilidades exportadas: `isUuid(value: string): boolean`, `getTodayIsoDate(): string` (fecha local en formato `YYYY-MM-DD`, calculada sin `toISOString()` para no desfasar por UTC; usa año/mes/día locales con `padStart`).

## `domain/routeGateway.ts`

Puerto `RouteGateway` con los 7 métodos (cero imports de React/DOM/http):

```ts
export interface RouteGateway {
  planRoutes(input: PlanRoutesInput): Promise<PlanRoutesResult>;
  getRoutes(filters?: RouteFilters): Promise<RouteSummary[]>;
  getRouteById(id: string): Promise<RouteDetail>;
  reorderStops(input: ReorderStopsInput): Promise<ReorderStopsResult>;
  cancelRoute(routeId: string): Promise<CancelRouteResult>;
  moveOrder(input: MoveOrderInput): Promise<MoveOrderResult>;
  placeLateOrder(input: LateOrderPlacementInput): Promise<LateOrderPlacementResult>;
}
```

## `application/routeUseCases.ts`

Los 7 casos de uso con `execute(...)`, inyección por constructor de `RouteGateway`, y `RouteUseCases` exactamente como en la Sección 6.3 del COMMON:
`PlanRoutesUseCase`, `GetRoutesUseCase`, `GetRouteByIdUseCase`, `ReorderRouteStopsUseCase`, `CancelRouteUseCase`, `MoveOrderUseCase`, `PlaceLateOrderUseCase`.

- `PlanRoutesUseCase.execute(input)` y `PlaceLateOrderUseCase.execute(input)`: si `input.idempotencyKey` es `undefined`, generan `crypto.randomUUID()` y lo envían al gateway (el CLI/puerto recibe la clave ya resuelta). Valida antes con los validadores de dominio y lanza `Error` con el primer mensaje en español si es inválido.
- `GetRoutesUseCase.execute(filters?: RouteFilters)`: normaliza filtros (no envíes `undefined`).
- `GetRouteByIdUseCase.execute(id)`: valida UUID y lanza `Error('El identificador de la ruta debe ser un UUID válido.')` si no lo es.
- `ReorderRouteStopsUseCase.execute(input)`, `CancelRouteUseCase.execute(routeId)`, `MoveOrderUseCase.execute(input)`: validan y delegan.

**Nota de tipos**: `execute` de cada clase debe aceptar exactamente el tipo del puerto (sin `unknown`) para que `Pick<..., 'execute'>` sea cómodo en el composition root.

## `infrastructure/http/`

- `response.ts`: guardas runtime `isRecord`, `isUuid`, `isRouteStatus`, `isStopOrderStatus`, `isDateOnly` (`YYYY-MM-DD`), `isTimeOnly` (`HH:mm`), `isNonNegativeInteger`, `isPositiveInteger`, y lectores `readRouteSummary(unknown): RouteSummary`, `readRouteSummaryList(unknown): { items: RouteSummary[]; limit: number; offset: number }`, `readRouteDetail(unknown): RouteDetail`, `readPlanResult(unknown)`, `readReorderResult(unknown)`, `readMoveResult(unknown)`, `readCancelResult(unknown)`, `readLatePlacementResult(unknown)`. Si el contrato no se cumple → `throw new Error('La respuesta del servidor no cumple el contrato de la API.')`.
- `httpRouteGateway.ts`: `HttpRouteGateway implements RouteGateway`, `constructor(httpClient: HttpClient)`:
  - `POST /route-plans` con body `{ serviceDate, capacityLimit: Number(capacityLimit) }` y cabecera `'Idempotency-Key': input.idempotencyKey` (usa `httpClient.post(url, body, { headers: { 'Idempotency-Key': key } })`).
  - `GET /routes` con `URLSearchParams` para `serviceDate`, `zoneId`, `limit`, `offset` (sólo los definidos). Respuesta `{ items, limit, offset }`.
  - `GET /routes/:id` → `RouteDetail`.
  - `PUT /routes/:id/stop-order` body `{ orderIds }`.
  - `POST /routes/:id/cancel` sin body (llama `httpClient.post(url)` sin segundo argumento).
  - `POST /route-moves` body `{ orderId, destinationRouteId }`.
  - `POST /late-order-placements` body `{ orderId, capacityLimit: Number(capacityLimit) }` + `Idempotency-Key`.
  - `capacityLimit` debe viajar como **number entero**, nunca string.
- Exporta `defaultRouteGateway` sólo si tiene sentido (constructor necesita `HttpClient`; usa `defaultHttpClient` como valor por defecto del constructor).

## `presentation/hooks/useRoutes.ts`

Hook(s) que orquesten estado y llamadas. Diseño sugerido (puedes refactorizar en varios hooks internos, pero `RouteManagementView` debe consumirlos):

```ts
export function useRoutes(useCases: RouteUseCases, options?: { readonly isAdmin: boolean | undefined }): UseRoutesResult
```

Debe cubrir:
- `routes: RouteSummary[]`, `isLoadingRoutes`, `routesError`, `loadRoutes(filters?: RouteFilters)`.
- `filters: RouteFilters` + `setFilters` + `applyFilters`.
- `selectedRoute: RouteDetail | null`, `isLoadingDetail`, `detailError`, `inspectRoute(routeId)`, `reloadSelectedRoute()`, `clearSelectedRoute()`.
- `planRoutes(input)` → devuelve `PlanRoutesResult | null`, setea `planError`/`planSuccess` (`Las rutas se generaron correctamente`), refresca listado.
- `reorderStops(orderIds)` → usa `selectedRoute.id`; en éxito recarga detalle y listado.
- `cancelRoute()` → usa `selectedRoute.id`; en éxito recarga y avisa.
- `moveOrder(orderId, destinationRouteId)` → en éxito recarga detalle y listado.
- `placeLateOrder(orderId, capacityLimit)` → devuelve `LateOrderPlacementResult | null`; refresca listado.
- Mensajes: `error`, `successMessage`, `clearFeedback`.
- Usa el patrón de protección contra respuestas obsoletas de `src/features/orders/presentation/hooks/useAsyncList.ts` (contador de versión + flag montado).

## `presentation/components/RouteManagementView.tsx`

```ts
export interface RouteManagementViewProps {
  useCases: RouteUseCases;
  zones: readonly Zone[];                       // import type { Zone } from '../../../zones/domain/index.js'
  pendingOrders?: readonly Order[] | undefined; // import type { Order } from '../../../orders/domain/index.js'
  isAdmin: boolean;
}
export const RouteManagementView: FC<RouteManagementViewProps>
```

Tres secciones (usa `Card`, `Button`, `TextInput`, `Select`, `Alert`, `EmptyState`, `Spinner`):

1. **Barra de Operaciones de Planificación — sólo si `isAdmin`**
   - Tarjeta **"Generar Plan de Rutas (POST /route-plans)"**: `TextInput type="date"` para `serviceDate` (por defecto la fecha de hoy vía `getTodayIsoDate()`), `TextInput type="number"` para `capacityLimit` (por defecto `4`), botón "Generar planificación". Al éxito muestra `<Alert type="success">` con `serviceDate` y la lista de `routeIds` (código monoespaciado) y refresca el listado.
   - Tarjeta **"Insertar Pedido Tardío (POST /late-order-placements)"**: `Select` de pedidos pendientes (usa `pendingOrders` filtrados por `status === 'pendiente'`; muestra `${deliveryAddress} — ${deliveryDate} ${deliveryTime}`) **o** `TextInput` para pegar un `orderId` UUID (con un selector "Elegir de la lista / Escribir UUID"), `TextInput type="number"` `capacityLimit`, botón "Insertar pedido tardío". Resultado:
     - `status === 'asignado_a_ruta'` → `<Alert type="success">` con `routeId` (y botón "Inspeccionar esa ruta" que llama `inspectRoute(routeId)`).
     - `status === 'pendiente'` → `<Alert type="warning">` "No hay repartidor disponible para insertar el pedido (NO_AVAILABLE_COURIER).".
   - Si `isAdmin === false`, muestra `<Alert type="info" title="Modo consulta">` y no renderices las tarjetas de operaciones.

2. **Filtros y Listado de Rutas (`GET /routes`)**
   - Formulario de filtros: `TextInput type="date"` `serviceDate`, `Select` `zoneId` (opción "Todas las zonas"), `TextInput type="number"` `limit` (default 25, min 1, max 100), botones "Filtrar", "Limpiar filtros" y "Actualizar".
   - Lista/tabla de rutas con: fecha de servicio, nombre de zona (resolución `zones.find(z => z.id === route.zoneId)?.name ?? route.zoneId`), estado como insignia con color por estado (`planificada`, `asignada`, `en_curso`, `completada`, `cancelada`), ocupación `${occupiedSlots} / ${capacityLimit}`, `courierId` si existe, y botón **"Inspeccionar paradas"** que llama `inspectRoute(route.id)`.
   - `EmptyState` si no hay rutas. `Spinner` si carga.

3. **Panel de Detalle y Operaciones de la Ruta Seleccionada (`GET /routes/:id`)**
   - Metadatos: ID, zona (nombre + id), `serviceDate`, `capacityLimit`, `occupiedSlots`, `status`, `courierId`.
   - Tabla de paradas ordenadas por `position`: posición, `orderId`, dirección, fecha/hora, estado.
   - **Reordenamiento (`PUT /routes/:id/stop-order`)**, visible sólo si `isAdmin` y la ruta es editable (`planificada` o `asignada`): botones "Subir" (`↑`) / "Bajar" (`↓`) en cada parada (con `aria-label` descriptivo, `disabled` en los extremos) que mantienen un borrador local del orden; botón **"Guardar nuevo orden de paradas"** habilitado sólo si el borrador difiere del orden guardado. Al cancelar el borrador, restaura el orden original.
   - **Cancelar Ruta (`POST /routes/:id/cancel`)**, visible sólo si `isAdmin`, `status` ∈ {`planificada`, `asignada`} y ninguna parada está en `recogido`/`en_camino`/`entregado`: botón `variant="danger"` "Cancelar ruta" + confirmación **inline** (panel "¿Confirma la cancelación de esta ruta?" con botones "Sí, cancelar" / "No, volver"), nunca `window.confirm`.
   - **Reubicación de parada (`POST /route-moves`)**, visible sólo si `isAdmin`: en cada parada con `status === 'asignado_a_ruta'`, un `Select` de ruta destino (rutas de `routes` con el mismo `zoneId` y `serviceDate` que la ruta actual, `id !==` ruta actual, `occupiedSlots < capacityLimit`, y `status` ∈ {`planificada`, `asignada`}) + botón "Mover pedido". Si no hay candidatas, muestra texto "No hay rutas compatibles con cupo disponible.".
   - Botón "Cerrar detalle" que llama `clearSelectedRoute()`.
   - Errores con `<Alert type="error">`; éxito con `<Alert type="success">`.

Refresca `pendingOrders` no es responsabilidad de esta vista (el coordinador le pasa la lista); si `pendingOrders` es `undefined` o vacía, el selector de pedido tardío debe seguir permitiendo escribir el UUID manualmente.

## `presentation/styles/routes.css`

Clases prefijadas `routes-` con variables de `tokens.css`. Incluye estilos para insignias de estado (colores por estado usando `--color-success/warning/error/primary`), tablas responsivas (contenedor con `overflow-x: auto`), grids de tarjetas de operaciones y el panel de detalle. No redefinas estilos globales.

## Criterios de aceptación

- [ ] 7 endpoints implementados exactamente con los contratos del COMMON (cabecera `Idempotency-Key` en `POST /route-plans` y `POST /late-order-placements`; `capacityLimit` como number).
- [ ] `domain/` y `application/` sin React/DOM/http.
- [ ] `RouteUseCases` y `RouteManagementView` con las firmas exactas de la Sección 6.3.
- [ ] Sin `any`; `import type`; imports relativos con `.js`; sin variables/imports sin usar; `noUncheckedIndexedAccess` respetado.
- [ ] `npm.cmd run typecheck` sin errores en `src/features/routes/**`.
- [ ] Textos en español con tildes y `ñ`; sin emojis decorativos (sólo `↑`/`↓` funcionales).

Al terminar, responde con: archivos creados, firmas exportadas clave, resultado de `typecheck` filtrado a tu carpeta y desviaciones.
