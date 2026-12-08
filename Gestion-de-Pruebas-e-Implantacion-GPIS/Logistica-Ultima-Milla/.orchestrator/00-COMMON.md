# Contexto Común — Orquestación Frontend `GPIS Última Milla`

> Documento compartido por TODOS los subagentes de la orquestación. Léelo completo antes de escribir código.

## 0. Rutas absolutas

- **Raíz del proyecto:** `C:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla`
- **Repositorio Frontend (ÚNICO que puedes modificar):** `C:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\GPIS-proyecto-final-ultima-milla-frontend`
- **Repositorio Backend (SOLO LECTURA de código, prohibido modificar):** `...\GPIS-proyecto-final-ultima-milla-backend`
- **Paquete DB (PROHIBIDO modificar archivos rastreados):** `...\db-proyecto`
- **Plan maestro completo (léelo si necesitas detalle):** `...\.orchestrator\plan.md`

## 1. Prohibiciones duras

1. **No modifiques** nada del backend, ni de `db-proyecto`, ni `package.json`, `package-lock.json`, `tsconfig.json`, `vite.config.ts`, `index.html`, ni `src/bootstrap/**` (salvo tarea que lo autorice expresamente), ni `src/shared/**` (salvo tarea que lo autorice expresamente), ni features fuera de tu alcance, ni `mobile/**`, `cypress/**`, `scripts/**`, `docs/**`.
2. **No ejecutes** `npm install`, `git`, `docker`, `npx` que descargue paquetes, ni servidores (`npm run dev`).
3. **Prohibido `any`**, `as any`, `window.alert`, `window.confirm`, `@ts-ignore`, `@ts-expect-error` y emojis decorativos en la interfaz.
4. **No cambies** firmas públicas ya existentes de componentes/hooks/usecases que estén listadas como contrato de integración (Sección 6 y brief de tu ola).

## 2. Comandos de verificación (Windows + sandbox)

Ejecuta con la herramienta `pwsh`:

```powershell
Set-Location "C:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\GPIS-proyecto-final-ultima-milla-frontend"
& npm.cmd run typecheck
```

- **NUNCA uses `2>&1`** ni redirecciones de stderr: el sandbox deniega los pipes y el comando falla con `Access to the path '\\.\pipe\...' is denied`. Ejecuta el comando directo.
- Usa `npm.cmd` (no `npm`) en PowerShell.
- **Otros subagentes trabajan en paralelo en otras carpetas de features.** El `typecheck` puede mostrar errores de archivos AJENOS a tu alcance o archivos nuevos que todavía no existen. Ignora esos errores: tu obligación es dejar **0 errores en los archivos de tu alcance**. Si un error ajeno te impide ver los tuyos, usa `node node_modules/typescript/bin/tsc --noEmit` y filtra mentalmente por rutas de tu carpeta.

## 3. Reglas de Clean Architecture (obligatorias)

Estructura por feature: `src/features/<feature>/{domain,application,infrastructure/http,presentation/{hooks,components,styles}}`.

- `domain/`: entidades, tipos, interfaces de puertos (`*Gateway`, `*Repository`), funciones puras `validate*`. **Cero imports de React, DOM, `fetch`, `localStorage` o `httpClient`.**
- `application/`: casos de uso con método `execute(...)`, inyección por constructor de puertos. **Cero imports de React o de `infrastructure/`.**
- `infrastructure/http/`: implementación del puerto usando `HttpClient` compartido + guardas de contrato en runtime (validar forma de la respuesta antes de devolver).
- `presentation/`: hooks `use*.ts`, componentes `*.tsx`, estilos `*.css`. Usa los componentes de `src/shared/ui/` y las variables de `src/shared/ui/tokens.css`.
- Cada feature tiene `index.ts` que reexporta `./domain/index.js`, `./application/index.js`, `./infrastructure/http/index.js`, `./presentation/index.js`.

## 4. TypeScript estricto — trampas que romperán el build

`tsconfig.json` activa: `strict`, `noUnusedLocals`, `noUnusedParameters`, `noUncheckedIndexedAccess`, `exactOptionalPropertyTypes`, `verbatimModuleSyntax`.

1. **`verbatimModuleSyntax`**: todo import de tipos debe ser `import type { X } from './x.js'` (o `import { type X }`). Importar un tipo como valor rompe el build.
2. **Extensiones `.js`** en TODO import relativo (`./index.js`, `../domain/index.js`).
3. **`exactOptionalPropertyTypes`**: declara `prop?: Tipo | undefined;` cuando la propiedad pueda recibir `undefined`. Para construir objetos con opcionales condicionales usa spread:
   ```ts
   const filters: RouteFilters = {
     ...(serviceDate ? { serviceDate } : {}),
     ...(zoneId ? { zoneId } : {}),
   };
   ```
   No asignes `undefined` a una propiedad opcional sin `| undefined` en su tipo.
4. **`noUncheckedIndexedAccess`**: `array[0]` es `T | undefined`. Usa `array[0] ?? fallback` o comprueba antes.
5. **`noUnusedLocals` / `noUnusedParameters`**: no dejes imports, variables ni parámetros sin usar (un parámetro no usado se prefija con `_`).
6. **JSX/React 19**: `import type { FC, FormEvent } from 'react'`; `import { useState } from 'react'` para valores. No importes `React` por defecto.
7. **IDs criptográficos**: usa `crypto.randomUUID()` (disponible en el navegador y en los tipos DOM).
8. En `.tsx` que usen `useEffect` con listas de dependencias, evita funciones recreadas; usa `useCallback`/`useMemo` como en el código existente.

## 5. Convención bilingüe

- **Código** (clases, funciones, variables, archivos, comentarios técnicos): **inglés**.
- **Textos de interfaz, `aria-label`, `title`, mensajes de validación y de error**: **español** con tildes y `ñ` correctas.

## 6. Contratos de integración obligatorios (los consumirá el composition root)

Cada feature debe exportar EXACTAMENTE estos nombres y firmas desde sus barriles (`index.ts`). El agente coordinador escribirá `src/bootstrap/compose-use-cases.ts` y `src/bootstrap/app.tsx` contra ellos y ejecutará `typecheck` + `build`.

### 6.1 `features/auth`

```ts
// domain/authUser.ts
export type AuthStatus = 'loading' | 'authenticated' | 'unauthenticated'; // puede vivir en el hook
export type HealthStatus = 'checking' | 'online' | 'offline';
export type AuthRole = 'personal' | 'repartidor' | 'cliente';
export type PublicRole = 'admin' | 'repartidor' | 'cliente';
export interface AuthUser {
  id: string;
  authSubject: string;
  email: string;
  role: AuthRole;
  publicRole: PublicRole;
  displayName: string | null;
  isActive: boolean;
  courierId: string | null;
}
export interface AuthSession { token: string; user: AuthUser; }
export interface LoginInput { email: string; password: string; }
export interface RegisterCustomerInput { email: string; password: string; displayName?: string | null | undefined; }
export interface CreateManagedUserInput { email: string; password: string; role: 'admin' | 'repartidor' | 'cliente'; displayName?: string | null | undefined; }

// application/authUseCases.ts
export interface AuthUseCases {
  checkHealth: Pick<CheckHealthUseCase, 'execute'>;
  login: Pick<LoginUseCase, 'execute'>;
  registerCustomer: Pick<RegisterCustomerUseCase, 'execute'>;
  getCurrentUser: Pick<GetCurrentUserUseCase, 'execute'>;
  logout: Pick<LogoutUseCase, 'execute'>;
  createManagedUser: Pick<CreateManagedUserUseCase, 'execute'>;
}

// presentation/hooks/useAuth.ts
export interface UseAuthResult {
  status: AuthStatus;
  user: AuthUser | null;
  healthStatus: HealthStatus;
  error: string | null;
  isSubmitting: boolean;
  login: (input: LoginInput) => Promise<boolean>;
  registerCustomer: (input: RegisterCustomerInput) => Promise<boolean>;
  createManagedUser: (input: CreateManagedUserInput) => Promise<AuthUser | null>;
  logout: () => Promise<void>;
  refreshMe: () => Promise<void>;
  retryHealth: () => void;
  clearError: () => void;
  forceSignOut: () => void; // limpia token + estado a 'unauthenticated' (usado por el handler 401)
}
export function useAuth(gateway: AuthGateway): UseAuthResult;

// infrastructure/http/authTokenStorage.ts
export const AUTH_TOKEN_STORAGE_KEY: string; // 'gpis_ultima_milla_jwt'
export function getToken(): string | null;
export function setToken(token: string): void;
export function clearToken(): void;

// infrastructure/http/httpAuthGateway.ts
export class HttpAuthGateway implements AuthGateway {
  constructor(httpClient: HttpClient);
}

// presentation/components
export const AuthView: FC<{ useCases: AuthUseCases }>;
export interface SessionBarProps {
  user: AuthUser;
  healthStatus: HealthStatus;
  isLoading?: boolean | undefined;
  verificationMessage?: string | null | undefined;
  onLogout: () => void;
  onVerifyProfile: () => void;
}
export const SessionBar: FC<SessionBarProps>;
export const AdminUserManagementView: FC<{ useCases: AuthUseCases }>;
```

### 6.2 `features/zones` y `features/orders`

```ts
// zones
export interface ZoneManagementViewProps {
  httpClient?: HttpClient | undefined;
  canCreateZone?: boolean | undefined; // default true
}
export const ZoneManagementView: FC<ZoneManagementViewProps>;
// ZoneRepository gana: getById(id: string): Promise<Zone | null>;
// Nuevo: application/getZoneByIdUseCase.ts -> export class GetZoneByIdUseCase
// ZoneList gana: onSelectZone?: ((id: string) => void) | undefined;

// orders (firma existente ampliada, compatible)
export interface OrderManagementViewProps {
  useCases: OrderUseCases;
  canCreateOrder?: boolean | undefined; // default true
}
export const OrderManagementView: FC<OrderManagementViewProps>;
```

### 6.3 `features/routes`

```ts
// application/routeUseCases.ts
export interface RouteUseCases {
  planRoutes: Pick<PlanRoutesUseCase, 'execute'>;
  getRoutes: Pick<GetRoutesUseCase, 'execute'>;
  getRouteById: Pick<GetRouteByIdUseCase, 'execute'>;
  reorderStops: Pick<ReorderRouteStopsUseCase, 'execute'>;
  cancelRoute: Pick<CancelRouteUseCase, 'execute'>;
  moveOrder: Pick<MoveOrderUseCase, 'execute'>;
  placeLateOrder: Pick<PlaceLateOrderUseCase, 'execute'>;
}

// presentation/components/RouteManagementView.tsx
export interface RouteManagementViewProps {
  useCases: RouteUseCases;
  zones: readonly Zone[];                    // import type { Zone } from '../../../zones/domain/index.js'
  pendingOrders?: readonly Order[] | undefined; // import type { Order } from '../../../orders/domain/index.js'
  isAdmin: boolean;
}
export const RouteManagementView: FC<RouteManagementViewProps>;

// infrastructure/http/httpRouteGateway.ts
export class HttpRouteGateway implements RouteGateway { constructor(httpClient: HttpClient); }
```

### 6.4 `features/couriers` y `features/deliveries`

```ts
// couriers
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
export const CourierFleetDispatchView: FC<CourierFleetDispatchViewProps>;
export class HttpCourierGateway implements CourierGateway { constructor(httpClient: HttpClient); }

// application/courierUseCases.ts
export interface CourierUseCases {
  createCourier: Pick<CreateCourierUseCase, 'execute'>;
  getCouriers: Pick<GetCouriersUseCase, 'execute'>;
  updateAvailability: Pick<UpdateCourierAvailabilityUseCase, 'execute'>;
  assignRoute: Pick<AssignRouteUseCase, 'execute'>;
  getActiveRoute: Pick<GetActiveCourierRouteUseCase, 'execute'>;
}

// deliveries
export interface DeliveryActor {
  readonly id: string;
  readonly role: 'personal' | 'repartidor' | 'cliente';
  readonly courierId: string | null;
  readonly displayName: string | null;
}
export interface DeliveryExecutionViewProps {
  useCases: DeliveryUseCases;
  courierUseCases: CourierUseCases; // import type { CourierUseCases } from '../../../couriers/application/courierUseCases.js'
  actor: DeliveryActor;
}
export const DeliveryExecutionView: FC<DeliveryExecutionViewProps>;
export class HttpDeliveryGateway implements DeliveryGateway { constructor(httpClient: HttpClient); }

// application/deliveryUseCases.ts
export interface DeliveryUseCases {
  getDeliveryOrder: Pick<GetDeliveryOrderUseCase, 'execute'>;
  changeStatus: Pick<ChangeDeliveryStatusUseCase, 'execute'>;
  completeRoute: Pick<CompleteRouteUseCase, 'execute'>;
}
```

> Nota: `OrderStatus` se importa como tipo desde `'../../../orders/domain/index.js'` (ya existe en el baseline).

## 7. Cliente HTTP compartido (ya implementado en Ola 1 — NO lo modifiques)

Archivo: `src/shared/infrastructure/http/httpClient.ts` (exportado también por `src/shared/infrastructure/http/index.js`).

```ts
export interface HttpClient {
  get<T>(endpoint: string, options?: RequestOptions): Promise<T>;
  post<T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T>;
  put<T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T>;
  patch<T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T>;
  delete<T>(endpoint: string, options?: RequestOptions): Promise<T>;
}
export interface RequestOptions extends Omit<RequestInit, 'headers'> {
  headers?: Record<string, string> | undefined;
}
export class HttpError extends Error {
  readonly status: number;
  readonly statusText: string;
  readonly details?: unknown;
  readonly code: string | undefined; // extraído de details.code o details.error.code
}
export class FetchHttpClient implements HttpClient { ... }
export const defaultHttpClient: FetchHttpClient;
```

- El **token JWT se inyecta automáticamente** en cada petición (`Authorization: Bearer <token>`) desde el proveedor configurado en el composition root. **NO** añadas cabeceras `Authorization` manualmente en los gateways.
- Para cabeceras adicionales usa el tercer argumento: `httpClient.post(url, body, { headers: { 'Idempotency-Key': key } })`.
- El **401** dispara el manejador global de sesión (el composition root limpia la sesión); tú solo propagas el `HttpError`.
- Formato de error del backend: `{ code, message, error: { code, message } }`; `error.message` ya queda en `HttpError.message`, y `error.code` en `HttpError.code`.

## 8. Componentes UI compartidos (ya existen — úsalos, no los modifiques)

`src/shared/ui/index.ts` reexporta y carga `tokens.css`:

- `Button` — props: `variant?: 'primary'|'secondary'|'outline'|'danger'|'ghost'`, `size?: 'sm'|'md'|'lg'`, `isLoading?`, `leftIcon?`, `rightIcon?`, y todas las de `<button>`. `type` por defecto es `'button'`.
- `TextInput` — `label: string` (obligatorio), `error?`, `helperText?`, `isRequired?` + props de `<input>`. Genera `htmlFor`/`id` y `aria-describedby`.
- `Select` — `label: string`, `options: { value: string; label: string; disabled?: boolean | undefined }[]`, `placeholder?`, `error?`, `helperText?`, `isRequired?` + props de `<select>`.
- `Alert` — `type?: 'info'|'success'|'error'|'warning'`, `title?`, `onClose?`, `children`.
- `Spinner` — `size?: 'sm'|'md'|'lg'`, `label?`.
- `EmptyState` — `title: string`, `description: string`, `icon?`, `action?`.
- `Card` — `variant?: 'elevated'|'outlined'|'flat'` + props de `<div>`.

Variables CSS disponibles en `src/shared/ui/tokens.css` (`--color-primary`, `--color-surface`, `--color-border`, `--color-text-main`, `--color-text-muted`, `--color-success*`, `--color-error*`, `--color-warning*`, `--radius-*`, `--shadow-*`, `--transition-*`). Usa `var(--token, fallback)`.

## 9. Matriz canónica de los 27 endpoints (referencia rápida)

| # | Método y ruta | Roles | Notas clave de request/response |
|:-:|:--|:--|:--|
| 1 | `GET /health` | público | `200 { status: 'ok' }` |
| 2 | `POST /auth/register` | público | body `{ email, password, displayName? }` → `201 { token, user: AuthUser }` (rol cliente) |
| 3 | `POST /auth/login` | público | body `{ email, password }` → `200 { token, user }` |
| 4 | `POST /auth/users` | personal | body `{ email, password, role: 'admin'\|'repartidor'\|'cliente', displayName? }` → `201 { user }` |
| 5 | `GET /auth/me` | todos | → `200 { user }` |
| 6 | `POST /auth/logout` | todos | → `200 { ok: true }` (revoca jti) |
| 7 | `POST /zones` | personal | body `{ name }` → `201 ZoneDto` |
| 8 | `GET /zones` | todos | → `200 { items: ZoneDto[] }` |
| 9 | `GET /zones/:id` | todos | → `200 ZoneDto` / `404` |
| 10 | `POST /orders` | personal, cliente | body `{ zoneId, deliveryAddress, deliveryDate:'YYYY-MM-DD', deliveryTime:'HH:mm' }` → `201 OrderDto` |
| 11 | `GET /orders` | todos | query `?deliveryDate&zoneId` → `200 { items: OrderDto[] }` |
| 12 | `GET /orders/:id` | todos | → `200 OrderDto` |
| 13 | `POST /route-plans` | personal | **header `Idempotency-Key: <uuid>`**, body `{ serviceDate, capacityLimit: number }` → `200 { serviceDate, routeIds: string[] }` |
| 14 | `GET /routes` | personal, repartidor | query `?serviceDate&zoneId&limit&offset` → `200 { items: RouteSummary[], limit, offset }` |
| 15 | `GET /routes/:id` | personal, repartidor | → `200 RouteDetail` (`RouteSummary & { stops: RouteStop[] }`) |
| 16 | `PUT /routes/:id/stop-order` | personal | body `{ orderIds: string[] }` → `200 { routeId, orderIds }` |
| 17 | `POST /routes/:id/cancel` | personal | sin body → `200 { routeId, status:'cancelada' }` |
| 18 | `POST /route-moves` | personal | body `{ orderId, destinationRouteId }` → `200 { orderId, routeId }` |
| 19 | `POST /late-order-placements` | personal | **header `Idempotency-Key`**, body `{ orderId, capacityLimit: number }` → `200 { orderId, status:'asignado_a_ruta', routeId }` o `{ orderId, status:'pendiente', reason:'NO_AVAILABLE_COURIER' }` |
| 20 | `POST /couriers` | personal | body `{ displayName, maxOrdersPerTrip: number }` → `201 CourierDto` |
| 21 | `GET /couriers` | personal | query `?available=true\|false&limit&offset` → `200 { items: CourierDto[], limit, offset }` |
| 22 | `PATCH /couriers/:id/availability` | personal, repartidor(su courierId) | body `{ isAvailable: boolean }` → `200 CourierDto` |
| 23 | `POST /courier-assignments` | personal | body `{ routeId, courierId }` → `200 { routeId, courierId, status:'asignada' }` |
| 24 | `GET /couriers/:id/route` | personal, repartidor(su courierId) | → `200 { item: ActiveCourierRoute \| null }` |
| 25 | `GET /delivery-orders/:id` | personal, repartidor | → `200 DeliveryOrderDto` |
| 26 | `POST /delivery-status-changes` | personal, repartidor(dueño ruta) | **header `Idempotency-Key`**, body `{ orderId, newStatus:'recogido'\|'en_camino'\|'entregado', expectedVersion: string }` → `200 { orderId, status, version }` |
| 27 | `POST /route-completions` | personal, repartidor(dueño ruta) | body `{ routeId }` → `200 { routeId, status:'completada' }` |

### Formas JSON exactas

```ts
interface AuthUser { id: string; authSubject: string; email: string; role: 'personal'|'repartidor'|'cliente'; publicRole: 'admin'|'repartidor'|'cliente'; displayName: string | null; isActive: boolean; courierId: string | null; }

interface ZoneDto { id: string; name: string; createdAt: string; updatedAt: string; }

interface OrderDto { id: string; zoneId: string; deliveryAddress: string; deliveryDate: string; deliveryTime: string; status: 'pendiente'|'asignado_a_ruta'|'recogido'|'en_camino'|'entregado'; createdAt: string; updatedAt: string; }

interface RouteSummary { id: string; zoneId: string; serviceDate: string; capacityLimit: number; status: 'planificada'|'asignada'|'en_curso'|'completada'|'cancelada'; courierId: string | null; occupiedSlots: number; }

interface RouteStop { orderId: string; position: number; deliveryAddress: string; deliveryDate: string; deliveryTime: string; status: 'asignado_a_ruta'|'recogido'|'en_camino'|'entregado'; }

interface CourierDto { id: string; displayName: string; maxOrdersPerTrip: number; isEnabled: boolean; isAvailable: boolean; createdAt: string; updatedAt: string; }

interface ActiveCourierRoute { routeId: string; zoneId: string; serviceDate: string; status: 'asignada'|'en_curso'; stops: Array<{ orderId: string; position: number; deliveryAddress: string; deliveryTime: string; status: 'asignado_a_ruta'|'recogido'|'en_camino'|'entregado' }>; }

interface DeliveryOrderDto { orderId: string; routeId: string | null; status: 'pendiente'|'asignado_a_ruta'|'recogido'|'en_camino'|'entregado'; version: string; deliveredAt: string | null; updatedAt: string; }
```

## 10. Calidad esperada

- Respuestas HTTP validadas en runtime en `infrastructure/http` (guardas `isRecord`, `isUuid`, extractores de campos); si el contrato no se cumple, lanza `Error('La respuesta del servidor no cumple el contrato de la API.')` como ya hace `features/orders/infrastructure/http/response.ts`.
- Manejo de errores de UI: `<Alert type="error">`, estados de carga con `Spinner`/`Button isLoading`, estados vacíos con `EmptyState`.
- Accesibilidad: `label` en todos los inputs/selects (los componentes compartidos lo exigen), `aria-label` en botones iconográficos, `role="status"`/`role="alert"` donde aplique, tablas con `aria-label`.
- Sin emojis decorativos: usa texto (`"Actualizar"`, `"Guardar"`, etc.) o símbolos tipográficos simples (`↻`, `↑`, `↓`) solo si son funcionales.
