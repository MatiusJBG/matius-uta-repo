# Ola 2 · Subagente W4 — `Couriers, Assignments & Deliveries Execution Implementer`

Lee PRIMERO y en su totalidad: `C:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\.orchestrator\00-COMMON.md`

## Alcance de archivos (EXCLUSIVO)

Puedes crear/modificar **únicamente** archivos bajo:

- `...\GPIS-proyecto-final-ultima-milla-frontend\src\features\couriers\`
- `...\GPIS-proyecto-final-ultima-milla-frontend\src\features\deliveries\`

(Esas carpetas aún no existen: créalas completas.) Nada de `src/shared/**`, `src/bootstrap/**`, otras features, ni configuración. Otros 3 subagentes trabajan en paralelo.

Puedes **leer** (no modificar) como referencia:
- `src/features/orders/domain/order.ts` (tipo `OrderStatus` que reutilizarás por import de tipo)
- `src/features/orders/presentation/hooks/useAsyncList.ts`, `src/features/orders/infrastructure/http/response.ts`
- `src/shared/ui/**`, `src/shared/infrastructure/http/httpClient.ts`
- Referencia de contrato de ruta activa ya usada por la app móvil: `mobile/src/features/assigned-route/**`

## Archivos a crear

```
src/features/couriers/index.ts
src/features/couriers/domain/index.ts
src/features/couriers/domain/courier.ts
src/features/couriers/domain/courierGateway.ts
src/features/couriers/application/index.ts
src/features/couriers/application/courierUseCases.ts
src/features/couriers/infrastructure/http/index.ts
src/features/couriers/infrastructure/http/response.ts
src/features/couriers/infrastructure/http/httpCourierGateway.ts
src/features/couriers/presentation/index.ts
src/features/couriers/presentation/hooks/useCouriers.ts
src/features/couriers/presentation/components/CourierFleetDispatchView.tsx
src/features/couriers/presentation/styles/couriers.css

src/features/deliveries/index.ts
src/features/deliveries/domain/index.ts
src/features/deliveries/domain/delivery.ts
src/features/deliveries/domain/deliveryGateway.ts
src/features/deliveries/application/index.ts
src/features/deliveries/application/deliveryUseCases.ts
src/features/deliveries/infrastructure/http/index.ts
src/features/deliveries/infrastructure/http/response.ts
src/features/deliveries/infrastructure/http/httpDeliveryGateway.ts
src/features/deliveries/presentation/index.ts
src/features/deliveries/presentation/hooks/useDeliveries.ts
src/features/deliveries/presentation/components/DeliveryExecutionView.tsx
src/features/deliveries/presentation/styles/deliveries.css
```

Puedes dividir vistas grandes en componentes auxiliares dentro de `presentation/components/` (p. ej. `CourierRegistryCard.tsx`, `CourierFleetCard.tsx`, `AssignmentCard.tsx`, `ActiveRoutePanel.tsx`, `DeliveryOrderInspector.tsx`, `DeliveryStopRow.tsx`).

---

# PARTE A — `features/couriers` (5 endpoints)

## `domain/courier.ts`

```ts
export interface Courier {
  readonly id: string;
  readonly displayName: string;
  readonly maxOrdersPerTrip: number;
  readonly isEnabled: boolean;
  readonly isAvailable: boolean;
  readonly createdAt: string;
  readonly updatedAt: string;
}
export interface CourierPage { readonly items: Courier[]; readonly limit: number; readonly offset: number; }
export interface CourierFilters {
  readonly available?: boolean | undefined;
  readonly limit?: number | undefined;
  readonly offset?: number | undefined;
}
export interface CreateCourierInput { readonly displayName: string; readonly maxOrdersPerTrip: number; }
export interface AssignCourierInput { readonly routeId: string; readonly courierId: string; }
export interface AssignCourierResult { readonly routeId: string; readonly courierId: string; readonly status: 'asignada'; }
export interface ActiveCourierRouteStop {
  readonly orderId: string;
  readonly position: number;
  readonly deliveryAddress: string;
  readonly deliveryTime: string;
  readonly status: 'asignado_a_ruta' | 'recogido' | 'en_camino' | 'entregado';
}
export interface ActiveCourierRoute {
  readonly routeId: string;
  readonly zoneId: string;
  readonly serviceDate: string;
  readonly status: 'asignada' | 'en_curso';
  readonly stops: readonly ActiveCourierRouteStop[];
}
```

Validadores puros con mensajes en español (`'El nombre del repartidor es obligatorio.'`, `'La capacidad debe ser un entero positivo.'`, `'Se requiere un UUID válido.'`, etc.):
- `isUuid(value: string): boolean`
- `validateCreateCourierInput(input): { isValid: boolean; errors: Record<string, string> }` — `displayName` no vacío tras `trim`, ≤ 120; `maxOrdersPerTrip` entero `1..2147483647`.
- `validateAssignCourierInput(input)` — ambos UUID.
- `statusLabel(courier): string` opcional (p. ej. `'Disponible'`, `'No disponible'`, `'Deshabilitado'`) si te resulta útil en la UI.

## `domain/courierGateway.ts`

```ts
export interface CourierGateway {
  createCourier(input: CreateCourierInput): Promise<Courier>;
  getCouriers(filters?: CourierFilters): Promise<CourierPage>;
  updateAvailability(courierId: string, isAvailable: boolean): Promise<Courier>;
  assignRoute(input: AssignCourierInput): Promise<AssignCourierResult>;
  getActiveRoute(courierId: string): Promise<ActiveCourierRoute | null>;
}
```

## `application/courierUseCases.ts`

Clases con `execute(...)` + `CourierUseCases` exactamente como la Sección 6.4 del COMMON:
`CreateCourierUseCase`, `GetCouriersUseCase`, `UpdateCourierAvailabilityUseCase`, `AssignRouteUseCase`, `GetActiveCourierRouteUseCase`.
Validan con los validadores de dominio y lanzan `Error` con el primer mensaje en español si son inválidos.

## `infrastructure/http/`

- `response.ts`: guardas runtime (`isRecord`, `isUuid`, `isIsoDateString`, ...) y `readCourier`, `readCourierPage`, `readAssignResult`, `readActiveRouteEnvelope` (`{ item: ActiveCourierRoute | null }`, ordena `stops` por `position`). Contrato inválido → `throw new Error('La respuesta del servidor no cumple el contrato de la API.')`.
- `httpCourierGateway.ts`: `HttpCourierGateway implements CourierGateway`, `constructor(httpClient: HttpClient)`:
  - `POST /couriers` body `{ displayName, maxOrdersPerTrip: Number(...) }` → `201 CourierDto`.
  - `GET /couriers` con `URLSearchParams`: incluye `available=true|false` **sólo si** `filters.available !== undefined`; incluye `limit`/`offset` si están definidos. Respuesta `{ items, limit, offset }`.
  - `PATCH /couriers/:id/availability` body `{ isAvailable }` usando **`httpClient.patch`**.
  - `POST /courier-assignments` body `{ routeId, courierId }` → `{ routeId, courierId, status: 'asignada' }`.
  - `GET /couriers/:id/route` → `{ item: ActiveCourierRoute | null }`.

## `presentation/hooks/useCouriers.ts`

```ts
export function useCouriers(useCases: CourierUseCases): UseCouriersResult
```
Cubre: `couriers`, `isLoadingCouriers`, `couriersError`, `refreshCouriers(filters?)`, filtro `availabilityFilter: 'all' | 'available' | 'unavailable'` + `setAvailabilityFilter`, `createCourier(input)`, `toggleAvailability(courier)`, `assignRoute(routeId, courierId)`, `activeRoute: ActiveCourierRoute | null`, `isLoadingActiveRoute`, `activeRouteError`, `loadActiveRoute(courierId)`, `selectedCourierId`, mensajes `successMessage`/`error`/`clearFeedback`. Protección contra respuestas obsoletas (contador de versión + flag montado).

## `presentation/components/CourierFleetDispatchView.tsx`

```ts
export interface DispatchableRoute {
  readonly id: string;
  readonly zoneId: string;
  readonly serviceDate: string;
  readonly status: string;
  readonly capacityLimit: number;
  readonly occupiedSlots: number;
}
export interface CourierFleetDispatchViewProps {
  useCases: CourierUseCases;
  listPlanifiedRoutes: () => Promise<readonly DispatchableRoute[]>;
}
export const CourierFleetDispatchView: FC<CourierFleetDispatchViewProps>
```

Vista de administración (rol `personal`), con estas tarjetas:
1. **Alta de Repartidor (`POST /couriers`)**: `TextInput` "Nombre del repartidor" (obligatorio), `TextInput type="number"` "Máximo de pedidos por viaje" (default `5`), botón "Registrar repartidor". Errores de validación por campo.
2. **Catálogo de Flota (`GET /couriers`)**: filtro segmentado (`Todos` / `Solo disponibles` / `No disponibles`) que dispara `getCouriers({ available })`, botón "Actualizar". Tabla con: nombre, capacidad, `isEnabled` ("Habilitado"/"Deshabilitado"), `isAvailable` con **switch botón** que ejecuta `PATCH /couriers/:id/availability` (texto del botón "Marcar disponible" / "Marcar no disponible", `aria-pressed`), botón **"Ver hoja de ruta activa"** que llama `loadActiveRoute(courier.id)`. Muestra ID UUID en monoespaciado.
3. **Hoja de Ruta Activa del repartidor seleccionado (`GET /couriers/:id/route`)**: si `null` → "El repartidor no tiene una ruta activa asignada."; si existe → `routeId`, `serviceDate`, `zoneId`, `status` y lista de paradas ordenadas por `position` con dirección, hora y estado.
4. **Asignación de Ruta a Repartidor (`POST /courier-assignments`)**: carga las rutas disponibles con `listPlanifiedRoutes()` (en un `useEffect` al montar y con botón "Recargar rutas"); `Select` de rutas **filtradas a `status === 'planificada'`** (etiqueta `${serviceDate} · ${zoneId} · ${occupiedSlots}/${capacityLimit}`), `Select` de repartidores **disponibles** (`isEnabled && isAvailable`), botón "Asignar ruta". Al éxito: `<Alert type="success">` con `routeId`/`courierId`, recarga flota, rutas y la hoja de ruta del repartidor.
   - Si `listPlanifiedRoutes()` falla (p. ej. 403), muestra `<Alert type="error">` con el mensaje y no rompas la vista.

Usa `Card`, `Button`, `TextInput`, `Select`, `Alert`, `Spinner`, `EmptyState`. Nunca `window.confirm`: si necesitas confirmar, usa confirmación inline.

## `presentation/styles/couriers.css`

Clases prefijadas `couriers-`/`fleet-` con variables de `tokens.css` (insignias de estado, tablas responsivas, grid de tarjetas).

---

# PARTE B — `features/deliveries` (3 endpoints)

## `domain/delivery.ts`

Reutiliza **por import de tipo** el estado de pedido existente:
```ts
import type { OrderStatus } from '../../../orders/domain/index.js';
```

```ts
export type DeliveryTransitionStatus = 'recogido' | 'en_camino' | 'entregado';

export interface DeliveryOrder {
  readonly orderId: string;
  readonly routeId: string | null;
  readonly status: OrderStatus;
  readonly version: string;       // entero positivo serializado como string ("1", "2", ...)
  readonly deliveredAt: string | null;
  readonly updatedAt: string;
}
export interface ChangeDeliveryStatusInput {
  readonly orderId: string;
  readonly newStatus: DeliveryTransitionStatus;
  readonly expectedVersion?: string | undefined; // si falta, el caso de uso consulta la versión actual
  readonly idempotencyKey?: string | undefined;
}
export interface ChangeDeliveryStatusResult { readonly orderId: string; readonly status: OrderStatus; readonly version: string; }
export interface CompleteRouteResult { readonly routeId: string; readonly status: 'completada'; }

export function getNextAllowedDeliveryStatus(current: OrderStatus): DeliveryTransitionStatus | null
// 'asignado_a_ruta' -> 'recogido'; 'recogido' -> 'en_camino'; 'en_camino' -> 'entregado'; resto -> null

export function deliveryActionLabel(next: DeliveryTransitionStatus): string
// 'recogido' -> 'Marcar recogido'; 'en_camino' -> 'Marcar en camino'; 'entregado' -> 'Marcar entregado'
```
Además: `isUuid`, `validateDeliveryOrder(value: unknown): DeliveryOrder` (si se usa aquí) o en `response.ts`; `validateChangeDeliveryStatusInput(input)` con `{ isValid, errors }` — `orderId` UUID, `newStatus` en la unión, `expectedVersion` si viene debe ser string decimal positiva `/^[1-9]\d*$/`.
`orderStatusLabel(status: OrderStatus): string` en español ("Pendiente", "Asignado a ruta", "Recogido", "En camino", "Entregado").

## `domain/deliveryGateway.ts`

```ts
export interface DeliveryGateway {
  getDeliveryOrder(orderId: string): Promise<DeliveryOrder>;
  changeStatus(input: { orderId: string; newStatus: DeliveryTransitionStatus; expectedVersion: string; idempotencyKey: string }): Promise<ChangeDeliveryStatusResult>;
  completeRoute(routeId: string): Promise<CompleteRouteResult>;
}
```

## `application/deliveryUseCases.ts`

`GetDeliveryOrderUseCase`, `ChangeDeliveryStatusUseCase`, `CompleteRouteUseCase` (con `execute(...)`) + `DeliveryUseCases` exactamente como la Sección 6.4.

- `ChangeDeliveryStatusUseCase.execute(input: ChangeDeliveryStatusInput)`:
  1. valida;
  2. **si `input.expectedVersion` no está definido, primero ejecuta `getDeliveryOrder(input.orderId)`** para obtener `version` (string);
  3. genera `idempotencyKey` con `crypto.randomUUID()` si no se proveyó;
  4. llama `gateway.changeStatus({ orderId, newStatus, expectedVersion, idempotencyKey })`.
  - El constructor recibe el gateway completo (necesita ambos métodos). Nunca conviertas `version` a `number`: debe viajar como **string**.
- `CompleteRouteUseCase.execute(routeId)` valida UUID y delega.
- `GetDeliveryOrderUseCase.execute(orderId)` valida UUID.

## `infrastructure/http/`

- `response.ts`: `readDeliveryOrder(unknown): DeliveryOrder`, `readStatusChangeResult(unknown)`, `readRouteCompletionResult(unknown)` con validación runtime estricta (incluido que `version` sea `string` decimal positiva y que `deliveredAt` sea `string | null`).
- `httpDeliveryGateway.ts`: `HttpDeliveryGateway implements DeliveryGateway`, `constructor(httpClient: HttpClient)`:
  - `GET /delivery-orders/:id`.
  - `POST /delivery-status-changes` body `{ orderId, newStatus, expectedVersion }` (string) + cabecera `'Idempotency-Key'`.
  - `POST /route-completions` body `{ routeId }`.

## `presentation/hooks/useDeliveries.ts`

```ts
export function useDeliveries(useCases: DeliveryUseCases, courierUseCases: CourierUseCases, actor: DeliveryActor): UseDeliveriesResult
```
Debe cubrir:
- `selectedCourierId: string` (para `repartidor`: `actor.courierId ?? ''`; para `personal`: seleccionable), `setSelectedCourierId`.
- `couriers: Courier[]` (sólo para `personal`, cargados con `courierUseCases.getCouriers.execute({})`), `isLoadingCouriers`, `couriersError`.
- `activeRoute: ActiveCourierRoute | null`, `isLoadingRoute`, `routeError`, `loadActiveRoute()` (usa el `courierId` efectivo).
- `courierAvailability: boolean | null` (obtenido del courier seleccionado si está en el catálogo) y `toggleAvailability()` que ejecuta `PATCH /couriers/:id/availability`.
- `deliveryRecords: Record<string, DeliveryOrder>` (detalle por `orderId`), `isLoadingDeliveryRecords`, `syncDeliveryRecord(orderId)` (ejecuta `GET /delivery-orders/:id`) y `syncAllDeliveryRecords()` (para cada parada de la ruta activa).
- `advanceStop(orderId)`: obtiene el registro actual (`syncDeliveryRecord` si no existe), calcula `getNextAllowedDeliveryStatus(record.status)`, ejecuta `POST /delivery-status-changes` y, al éxito, actualiza el registro con la nueva `version`/`status`, recarga la hoja de ruta y todos los registros.
- `completeActiveRoute()`: ejecuta `POST /route-completions` con `activeRoute.routeId`; al éxito mensaje y recarga la ruta.
- `inspectorOrderId`, `inspectOrder(orderId)` con `GET /delivery-orders/:id` (inspector individual).
- `error`, `successMessage`, `clearFeedback`. Protección contra respuestas obsoletas.

## `presentation/components/DeliveryExecutionView.tsx`

```ts
export interface DeliveryActor {
  readonly id: string;
  readonly role: 'personal' | 'repartidor' | 'cliente';
  readonly courierId: string | null;
  readonly displayName: string | null;
}
export interface DeliveryExecutionViewProps {
  useCases: DeliveryUseCases;
  courierUseCases: CourierUseCases;   // import type { CourierUseCases } from '../../../couriers/application/courierUseCases.js'
  actor: DeliveryActor;
}
export const DeliveryExecutionView: FC<DeliveryExecutionViewProps>
```

Secciones (usa `Card`, `Button`, `TextInput`, `Select`, `Alert`, `Spinner`, `EmptyState`):
1. **Selector de repartidor** (sólo `personal`): `Select` con el catálogo (`GET /couriers`), etiqueta `${displayName} · ${isAvailable ? 'Disponible' : 'No disponible'}`. Para `repartidor`: muestra un encabezado con su `displayName` y `courierId`; si `courierId` es `null`, muestra `<Alert type="warning">` "Tu cuenta no tiene un repartidor vinculado; no es posible operar entregas." y deshabilita el resto.
2. **Panel de Estado del Repartidor**: disponibilidad actual y botón para alternarla (`PATCH /couriers/:id/availability`), con `aria-pressed`.
3. **Panel de Hoja de Ruta Activa (`GET /couriers/:id/route`)**: botón "Cargar hoja de ruta" y recarga automática al cambiar de repartidor. Muestra `routeId`, `serviceDate`, `zoneId`, `status` (`asignada`/`en_curso`) y, por cada parada ordenada por `position`:
   - `orderId`, dirección, hora, estado actual (del registro de entrega sincronizado si existe, si no del stop);
   - `version` y `deliveredAt`/`updatedAt` del registro `GET /delivery-orders/:id` (con botón "Sincronizar" por parada y botón global "Sincronizar estados");
   - botón de acción con `deliveryActionLabel(next)` que ejecuta `POST /delivery-status-changes` con `expectedVersion` (string) y muestra el error del backend si falla (p. ej. `DATA_CONFLICT` por versión desactualizada → `<Alert type="error">` y sugerir sincronizar);
   - deshabilitado si `next === null` (pedido ya entregado) mostrando texto "Pedido entregado".
   - **Botón "Completar Ruta" (`POST /route-completions`)**: habilitado sólo si `activeRoute.status === 'en_curso'` y todas las paradas están en estado `entregado`; si no, muestra la razón (texto) junto al botón deshabilitado.
4. **Inspector Individual de Orden de Entrega (`GET /delivery-orders/:id`)**: `TextInput` para `orderId` (UUID) o `Select` rápido con las paradas de la ruta activa; botón "Consultar estado de entrega"; muestra `orderId`, `routeId`, `status` legible, `version`, `deliveredAt`, `updatedAt`.

## `presentation/styles/deliveries.css`

Clases prefijadas `deliveries-` con variables de `tokens.css` (timeline de paradas, insignias de estado, panel de acciones).

---

## Criterios de aceptación

- [ ] 8 endpoints implementados exactamente con los contratos del COMMON: `Idempotency-Key` en `POST /delivery-status-changes`; `expectedVersion` **string**; `capacityLimit`/`maxOrdersPerTrip` como number; `PATCH` con `httpClient.patch`.
- [ ] `domain/` y `application/` sin React/DOM/http.
- [ ] `CourierUseCases`, `CourierFleetDispatchView`, `DeliveryUseCases`, `DeliveryExecutionView` con las firmas exactas de la Sección 6.4.
- [ ] Sin `any`; `import type`; imports relativos con `.js`; nada sin usar; `noUncheckedIndexedAccess` respetado.
- [ ] `npm.cmd run typecheck` sin errores en `src/features/couriers/**` y `src/features/deliveries/**`.
- [ ] Textos en español con tildes y `ñ`; sin emojis decorativos.

Al terminar, responde con: archivos creados, firmas exportadas clave, resultado de `typecheck` filtrado a tus carpetas y desviaciones.
