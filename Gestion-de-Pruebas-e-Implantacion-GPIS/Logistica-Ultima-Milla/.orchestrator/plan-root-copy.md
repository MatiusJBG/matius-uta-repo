# Plan Maestro de Ejecución para Agente Orquestador — Frontend Completo (`GPIS Última Milla`)

> [!IMPORTANT]
> **Propósito de este Documento:**
> Este documento es un **Playbook Maestro de Orquestación Auto-Contenido** diseñado para ser ejecutado por un **Agente Orquestador** (junto con el comando `/goal`). Contiene el contexto completo del sistema, el contrato exacto de los **27 endpoints del Backend**, las brechas actuales del Frontend, la división de trabajo en **olas de subagentes paralelos** (investigadores, implementadores y auditores de calidad), y el protocolo exacto para preparar el entorno, correr el sistema en vivo, probar todos los flujos sin errores, **detener los servidores al finalizar** y entregar al usuario las instrucciones de prueba manual.

---

## 1. Contexto del Entorno y Reglas Inquebrantables

### 1.1 Rutas de Trabajo y Estado Inicial (Ya Sincronizado)
- **Directorio Raíz del Proyecto:** `c:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla`
- **Repositorio Backend (SOLO LECTURA DE CÓDIGO):**
  - Ruta: `c:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\GPIS-proyecto-final-ultima-milla-backend`
  - Rama actual: `develop` en commit `639439a` (igualado con `origin/develop`).
  - `.env`: Ya creado y configurado con `PORT=3000`, `WEB_ORIGIN=http://127.0.0.1:5173`, `DATABASE_URL=postgresql://logistica_app:<APP_PASSWORD>@127.0.0.1:5432/logistica`, `DATABASE_PACKAGE_DIR=../db-proyecto`, `JWT_SECRET` y `JWT_EXPIRES_IN_SECONDS=86400`.
  - Estado: `npm run db:verify`, `npm run db:generate`, `npm run typecheck`, `npm run lint`, `npm run test:unit` (31/31) y `npm run build` aprobados.
- **Repositorio Frontend (OBJETIVO DE IMPLEMENTACIÓN):**
  - Ruta: `c:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\GPIS-proyecto-final-ultima-milla-frontend`
  - Rama actual: `develop` en commit `4ed5120` (igualado con `origin/develop`).
  - `.env`: Ya creado con `VITE_API_BASE_URL=http://localhost:3000`.
- **Paquete de Base de Datos Externo (`db-proyecto`):**
  - Ruta: `c:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\db-proyecto`
  - Ya actualizado con las 6 migraciones SQL (`001_schema.sql` a `006_auth_revocation.sql`) extraídas de `.ci/database-package.zip` conservando su `.env` local (`POSTGRES_PORT=5432`, `COMPOSE_PROJECT_NAME=logistica`).
- **Estándares de Ingeniería (Vault JAGUAR):**
  - Consultar `C:\Users\Matius\Desktop\JAGUAR\software-engineering\` y `C:\Users\Matius\Desktop\JAGUAR\profile-and-patterns\`.

### 1.2 Reglas de Oro (Restricciones Duras)
1. **Prohibido modificar archivos rastreados del Backend o de `db-proyecto`:** El pipeline del backend valida los hashes SHA-256 de los 12 archivos de `db-proyecto` contra `.ci/database-package.json`.
2. **NO hacer `git merge` de `origin/feature/sprint-03-alexis-dispatch` (`90946b1`):**
   - Esa rama remota fue programada contra contratos antiguos que **no existen** en el backend real (llamaba a `POST /routes/:id/dispatch` en lugar de `POST /courier-assignments`, y a `GET /couriers?isEnabled=true` leyendo `courier.name` en lugar de `GET /couriers?available=true` con `courier.displayName`).
   - Implementa los módulos directamente sobre `develop` siguiendo los contratos reales de la Sección 2.
3. **Clean Architecture Estricta en cada Feature (`src/features/<feature>/`):**
   - `domain/`: Entidades, tipos, interfaces de puertos (`*Gateway` / `*Repository`) y funciones puras de validación (`validate*`). **Cero imports** de React, DOM o `httpClient`.
   - `application/`: Casos de uso con método `execute(...)` e inyección por constructor de puertos de dominio. **Cero imports** de React o `infrastructure`.
   - `infrastructure/http/`: Implementación de gateways/repositorios usando `HttpClient` y guardas de contrato (`response.ts`).
   - `presentation/`: Hooks (`hooks/use*.ts`), componentes (`components/*.tsx`) y estilos (`styles/*.css`) usando los componentes de `src/shared/ui/` y variables de `src/shared/ui/tokens.css`.
4. **TypeScript Estricto (`tsconfig.json` del Frontend):**
   - Tiene activados `strict: true`, `noUncheckedIndexedAccess: true`, **`exactOptionalPropertyTypes: true`** y **`verbatimModuleSyntax: true`**.
   - Toda propiedad opcional que pueda recibir `undefined` explícitamente debe declararse como `prop?: Type | undefined;`.
   - Todo import de tipos debe usar `import type { ... }` o `import { type ... }`.
   - Todo import relativo entre archivos TypeScript debe llevar extensión `.js` (ej. `import { ... } from './index.js'`).
   - **Prohibido usar `any`**, `window.alert`, `window.confirm` o emojis decorativos en la interfaz.
5. **Convención Bilingüe:**
   - Identificadores de código (clases, funciones, variables, archivos) en **inglés**.
   - Textos de interfaz de usuario, etiquetas ARIA y mensajes de validación/error en **español** con tildes y `ñ` correctas.

---

## 2. Especificación Canónica de los 27 Endpoints del Backend vs. Estado Actual del Frontend

### 2.1 Sobre Común de Errores y Cabeceras del Backend
- **CORS permitido:** `Origin: http://127.0.0.1:5173` (el dev server de Vite corre en `127.0.0.1:5173`).
- **Cabeceras permitidas en CORS:** `Content-Type, Authorization, Idempotency-Key`.
- **Sobre JSON de Error en todos los módulos:**
  ```json
  {
    "code": "VALIDATION_ERROR | UNAUTHORIZED | FORBIDDEN | NOT_FOUND | ZONE_NOT_FOUND | ORDER_NOT_FOUND | ROUTE_NOT_FOUND | COURIER_NOT_FOUND | DATA_CONFLICT | EMAIL_ALREADY_EXISTS | INVALID_CREDENTIALS | USER_INACTIVE | PERSISTENCE_UNAVAILABLE",
    "message": "Mensaje legible en español.",
    "error": {
      "code": "...",
      "message": "Mensaje legible en español."
    }
  }
  ```

### 2.2 Matriz Detallada de los 27 Endpoints

| # | Módulo | Método y Endpoint | Roles RBAC | Headers Requeridos | Request Body / Query Params | Response Exitosa | Estado Actual en Frontend |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | Health | `GET /health` | Público | — | — | `200`: `{ "status": "ok" }` | ❌ No implementado |
| **2** | Auth | `POST /auth/register` | Público | `Content-Type: application/json` | `{ email: string, password: string, displayName?: string \| null }` (`password` 8..128 chars) | `201`: `{ token: string, user: AuthUser }` (crea rol `'cliente'`) | ❌ No implementado |
| **3** | Auth | `POST /auth/login` | Público | `Content-Type: application/json` | `{ email: string, password: string }` | `200`: `{ token: string, user: AuthUser }` | ❌ No implementado |
| **4** | Auth | `POST /auth/users` | `personal` | `Authorization: Bearer <jwt>` | `{ email: string, password: string, role: "admin" \| "personal" \| "repartidor" \| "cliente", displayName?: string \| null }` | `201`: `{ user: AuthUser }` | ❌ No implementado |
| **5** | Auth | `GET /auth/me` | `personal`, `repartidor`, `cliente` | `Authorization: Bearer <jwt>` | — | `200`: `{ user: AuthUser }` | ❌ No implementado |
| **6** | Auth | `POST /auth/logout` | `personal`, `repartidor`, `cliente` | `Authorization: Bearer <jwt>` | — | `200`: `{ "ok": true }` (revoca `jti` en BD) | ❌ No implementado |
| **7** | Zones | `POST /zones` | `personal` | `Authorization: Bearer <jwt>` | `{ name: string }` | `201`: `ZoneDto` (`{ id, name, createdAt, updatedAt }`) | ⚠️ Implementado sin JWT ni filtro RBAC |
| **8** | Zones | `GET /zones` | `personal`, `repartidor`, `cliente` | `Authorization: Bearer <jwt>` | — | `200`: `{ items: ZoneDto[] }` | ⚠️ `httpZoneRepository` no lee `data.items` (solo array, `data.data`, `data.zones`) |
| **9** | Zones | `GET /zones/:id` | `personal`, `repartidor`, `cliente` | `Authorization: Bearer <jwt>` | Path `:id` (UUID) | `200`: `ZoneDto` | ❌ No implementado en UI ni repo |
| **10** | Orders | `POST /orders` | `personal`, `cliente` | `Authorization: Bearer <jwt>` | `{ zoneId: uuid, deliveryAddress: string, deliveryDate: "YYYY-MM-DD", deliveryTime: "HH:mm" }` (`deliveryDate >= hoy America/Guayaquil`) | `201`: `OrderDto` (`status: "pendiente"`) | ⚠️ Implementado sin JWT ni bloqueo para `repartidor` |
| **11** | Orders | `GET /orders` | `personal`, `repartidor`, `cliente` | `Authorization: Bearer <jwt>` | Query opcional: `?deliveryDate=YYYY-MM-DD&zoneId=<uuid>` (si es `cliente`, el backend filtra solo sus propios pedidos) | `200`: `{ items: OrderDto[] }` | ⚠️ Implementado sin JWT |
| **12** | Orders | `GET /orders/:id` | `personal`, `repartidor`, `cliente` | `Authorization: Bearer <jwt>` | Path `:id` (UUID) | `200`: `OrderDto` | ⚠️ Implementado sin JWT |
| **13** | Routes | `POST /route-plans` | `personal` | `Authorization: Bearer <jwt>`, `Idempotency-Key: <uuid>` | `{ serviceDate: "YYYY-MM-DD", capacityLimit: number }` (`capacityLimit` entero positivo JSON) | `200`: `{ serviceDate: string, routeIds: string[] }` | ❌ No implementado |
| **14** | Routes | `GET /routes` | `personal`, `repartidor` | `Authorization: Bearer <jwt>` | Query opcional: `?serviceDate=YYYY-MM-DD&zoneId=<uuid>&limit=1..100&offset=0..N` | `200`: `{ items: RouteSummary[], limit: number, offset: number }` | ❌ No implementado |
| **15** | Routes | `GET /routes/:id` | `personal`, `repartidor` | `Authorization: Bearer <jwt>` | Path `:id` (UUID) | `200`: `RouteDetail` (`RouteSummary & { stops: RouteStop[] }`) | ❌ No implementado |
| **16** | Routes | `PUT /routes/:id/stop-order` | `personal` | `Authorization: Bearer <jwt>` | Path `:id` (route UUID), Body `{ orderIds: string[] }` (conjunto exacto de paradas activas en nuevo orden) | `200`: `{ routeId: string, orderIds: string[] }` | ❌ No implementado |
| **17** | Routes | `POST /routes/:id/cancel` | `personal` | `Authorization: Bearer <jwt>` | Path `:id` (route UUID), sin body (solo rutas `planificada`/`asignada` sin recogidas) | `200`: `{ routeId: string, status: "cancelada" }` | ❌ No implementado |
| **18** | Routes | `POST /route-moves` | `personal` | `Authorization: Bearer <jwt>` | `{ orderId: uuid, destinationRouteId: uuid }` (misma zona y fecha, con cupo libre) | `200`: `{ orderId: string, routeId: string }` | ❌ No implementado |
| **19** | Routes | `POST /late-order-placements` | `personal` | `Authorization: Bearer <jwt>`, `Idempotency-Key: <uuid>` | `{ orderId: uuid, capacityLimit: number }` | `200`: `{ orderId, status: "asignado_a_ruta", routeId }` **o** `{ orderId, status: "pendiente", reason: "NO_AVAILABLE_COURIER" }` | ❌ No implementado |
| **20** | Couriers | `POST /couriers` | `personal` | `Authorization: Bearer <jwt>` | `{ displayName: string, maxOrdersPerTrip: number }` | `201`: `CourierDto` (`isEnabled: true, isAvailable: false`) | ❌ No implementado |
| **21** | Couriers | `GET /couriers` | `personal` | `Authorization: Bearer <jwt>` | Query opcional: `?available=true\|false&limit=1..100&offset=0..N` | `200`: `{ items: CourierDto[], limit: number, offset: number }` | ❌ No implementado |
| **22** | Couriers | `PATCH /couriers/:id/availability` | `personal`, `repartidor` (solo su `courierId`) | `Authorization: Bearer <jwt>` | Path `:id` (courier UUID), Body `{ isAvailable: boolean }` | `200`: `CourierDto` actualizado | ❌ No implementado |
| **23** | Couriers | `POST /courier-assignments` | `personal` | `Authorization: Bearer <jwt>` | `{ routeId: uuid, courierId: uuid }` (ruta `planificada` con $\ge 1$ parada; repartidor disponible y con cupo) | `200`: `{ routeId: string, courierId: string, status: "asignada" }` | ❌ No implementado |
| **24** | Couriers | `GET /couriers/:id/route` | `personal`, `repartidor` (solo su `courierId`) | `Authorization: Bearer <jwt>` | Path `:id` (courier UUID) | `200`: `{ item: ActiveCourierRoute \| null }` | ❌ No implementado en web (solo en `mobile/`) |
| **25** | Deliveries | `GET /delivery-orders/:id` | `personal`, `repartidor` | `Authorization: Bearer <jwt>` | Path `:id` (order UUID) | `200`: `{ orderId, routeId: string\|null, status, version: string, deliveredAt: string\|null, updatedAt }` | ❌ No implementado |
| **26** | Deliveries | `POST /delivery-status-changes` | `personal`, `repartidor` (dueño de ruta) | `Authorization: Bearer <jwt>`, `Idempotency-Key: <uuid>` | `{ orderId: uuid, newStatus: "recogido" \| "en_camino" \| "entregado", expectedVersion: string }` (**Nota:** `expectedVersion` DEBE ser `string` decimal, ej. `"2"`) | `200`: `{ orderId: string, status: string, version: string }` | ❌ No implementado |
| **27** | Deliveries | `POST /route-completions` | `personal`, `repartidor` (dueño de ruta) | `Authorization: Bearer <jwt>` | `{ routeId: uuid }` (requiere ruta en `en_curso` y todas las paradas en `entregado`) | `200`: `{ routeId: string, status: "completada" }` | ❌ No implementado |

### 2.3 Formas JSON Exactas de Referencia

```ts
// AuthUser (devuelto en /auth/register, /auth/login, /auth/users, /auth/me)
interface AuthUser {
  id: string;
  authSubject: string;
  email: string;
  role: 'personal' | 'repartidor' | 'cliente';
  publicRole: 'admin' | 'repartidor' | 'cliente';
  displayName: string | null;
  isActive: boolean;
  courierId: string | null;
}

// RouteSummary (devuelto en GET /routes -> items[])
interface RouteSummary {
  id: string;
  zoneId: string;
  serviceDate: string; // "YYYY-MM-DD"
  capacityLimit: number;
  status: 'planificada' | 'asignada' | 'en_curso' | 'completada' | 'cancelada';
  courierId: string | null;
  occupiedSlots: number;
}

// RouteStop (devuelto en GET /routes/:id -> stops[])
interface RouteStop {
  orderId: string;
  position: number;
  deliveryAddress: string;
  deliveryDate: string; // "YYYY-MM-DD"
  deliveryTime: string; // "HH:mm"
  status: 'asignado_a_ruta' | 'recogido' | 'en_camino' | 'entregado';
}

// CourierDto (devuelto en POST /couriers, GET /couriers -> items[], PATCH /couriers/:id/availability)
interface CourierDto {
  id: string;
  displayName: string;
  maxOrdersPerTrip: number;
  isEnabled: boolean;
  isAvailable: boolean;
  createdAt: string;
  updatedAt: string;
}

// ActiveCourierRoute (devuelto en GET /couriers/:id/route -> { item: ActiveCourierRoute | null })
interface ActiveCourierRoute {
  routeId: string;
  zoneId: string;
  serviceDate: string;
  status: 'asignada' | 'en_curso';
  stops: Array<{
    orderId: string;
    position: number;
    deliveryAddress: string;
    deliveryTime: string;
    status: 'asignado_a_ruta' | 'recogido' | 'en_camino' | 'entregado';
  }>;
}

// DeliveryOrderDto (devuelto en GET /delivery-orders/:id)
interface DeliveryOrderDto {
  orderId: string;
  routeId: string | null;
  status: 'pendiente' | 'asignado_a_ruta' | 'recogido' | 'en_camino' | 'entregado';
  version: string; // BigInt serializado como string decimal positivo ("1", "2", ...)
  deliveredAt: string | null;
  updatedAt: string;
}
```

---

## 3. Plan de Orquestación por Olas y Tareas para Subagentes

### Ola 0: Investigación Previa de Confirmación (Subagentes `research` en Paralelo)
- **Tarea `R1` (`Frontend Baseline Check`):** Leer `src/shared/infrastructure/http/httpClient.ts`, `src/shared/ui/index.ts`, `src/bootstrap/app.tsx` y `src/bootstrap/compose-use-cases.ts`.
- **Tarea `R2` (`Environment & Docker Check`):** Comprobar si `docker info` responde y verificar que `.env` existe tanto en Backend como en Frontend.

---

### Ola 1: Fundación HTTP Compartida (Tarea `F0` — Secuencial)

- **Propietario de archivos:**
  - `src/shared/infrastructure/http/httpClient.ts`
  - `src/shared/infrastructure/http/index.ts`
- **Cambios exactos a realizar:**
  1. En `HttpError`:
     - Extraer el mensaje desde `details.message` o `details.error.message`.
     - Añadir propiedad `public readonly code?: string | undefined` extraída de `details.code` o `details.error.code`.
  2. En la interfaz `HttpClient`:
     - Añadir `patch<T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T>;`.
  3. En `FetchHttpClient`:
     - Añadir métodos `setAccessTokenProvider(fn: (() => string | null) | undefined): void` y `setUnauthorizedHandler(fn: (() => void) | undefined): void`.
     - En `request<T>`: si `this.getAccessToken?.()` devuelve un token no vacío y no existe `headers['Authorization']`, asignar `headers['Authorization'] = "Bearer " + token`.
     - Si `!response.ok` y `response.status === 401` y el endpoint no es `/auth/login` ni `/auth/register`, invocar `this.onUnauthorized?.()` antes de lanzar `HttpError`.
     - Implementar `public async patch<T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T>` llamando a `this.request<T>(endpoint, { ...options, method: 'PATCH', body })`.
- **Verificación de `F0`:** `npm run typecheck` debe pasar sin errores.

---

### Ola 2: Implementación Paralela de Features (4 Subagentes `self` en Paralelo)

> [!CAUTION]
> **Regla Cardinal de Propiedad de Archivos en la Ola 2:**
> Ningún subagente `W1..W4` puede tocar `src/bootstrap/*` ni `src/shared/*`. Cada uno trabaja exclusivamente dentro de su carpeta `src/features/<su-modulo>/**`.

#### Subagente `W1`: `Auth, Session, Admin Users & Health Implementer`
- **Tipo de subagente:** `self`
- **Propiedad exclusiva de archivos:** `src/features/auth/**`
- **Endpoints que debe implementar (6/6):**
  1. `GET /health`
  2. `POST /auth/login`
  3. `POST /auth/register`
  4. `GET /auth/me`
  5. `POST /auth/logout`
  6. `POST /auth/users`
- **Estructura de archivos a crear:**
  - `src/features/auth/domain/authUser.ts`: Interfaces `AuthUser`, `AuthSession`, `LoginInput`, `RegisterCustomerInput`, `CreateManagedUserInput`, `HealthStatus` y validadores puros (`validateLoginInput`, `validateRegisterCustomerInput`, `validateCreateManagedUserInput`).
  - `src/features/auth/domain/authGateway.ts`: Interfaz `AuthGateway` con `checkHealth()`, `login(input)`, `registerCustomer(input)`, `getCurrentUser()`, `logout()`, `createManagedUser(input)`.
  - `src/features/auth/application/authUseCases.ts`: Casos de uso `CheckHealthUseCase`, `LoginUseCase`, `RegisterCustomerUseCase`, `GetCurrentUserUseCase`, `LogoutUseCase`, `CreateManagedUserUseCase` e interfaz `AuthUseCases`.
  - `src/features/auth/infrastructure/http/authTokenStorage.ts`: Persistencia de JWT en `localStorage` (`gpis_ultima_milla_jwt`).
  - `src/features/auth/infrastructure/http/httpAuthGateway.ts`: Implementación de `AuthGateway`.
  - `src/features/auth/presentation/hooks/useAuth.ts`: Hidratación inicial con `GET /auth/me`, estado de sesión y salud del API (`GET /health`).
  - `src/features/auth/presentation/components/AuthView.tsx`: Pestañas **Iniciar sesión** y **Registrarse como cliente**, indicador `GET /health`, y botones de autocompletado rápido para las 4 cuentas locales de prueba (`Admin`, `Repartidor 1`, `Repartidor 2`, `Cliente`).
  - `src/features/auth/presentation/components/SessionBar.tsx`: Muestra usuario activo, insignia de rol, `courierId`, botón **Verificar perfil (`/auth/me`)** y botón **Cerrar sesión (`/auth/logout`)**.
  - `src/features/auth/presentation/components/AdminUserManagementView.tsx`: Vista para `personal` que consume `POST /auth/users` (`admin`, `repartidor`, `cliente`).
  - `src/features/auth/presentation/styles/auth.css` y `index.ts`.

#### Subagente `W2`: `Zones & Orders Complete Parity Implementer`
- **Tipo de subagente:** `self`
- **Propiedad exclusiva de archivos:** `src/features/zones/**` y `src/features/orders/**`
- **Endpoints que debe cubrir y perfeccionar (6/6):**
  1. `GET /zones`
  2. `POST /zones`
  3. `GET /zones/:id` (**nuevo en UI y repositorio**)
  4. `POST /orders`
  5. `GET /orders`
  6. `GET /orders/:id`
- **Cambios exactos a realizar:**
  1. `src/features/zones/domain/zoneRepository.ts`: Añadir `getById(id: string): Promise<Zone | null>;`.
  2. `src/features/zones/application/getZoneByIdUseCase.ts`: Crear `GetZoneByIdUseCase` validando UUID.
  3. `src/features/zones/infrastructure/http/httpZoneRepository.ts`: En `getAll()`, soportar `{ items: Zone[] }`. Implementar `getById(id)` llamando a `GET /zones/:id` (retorna `null` en 404).
  4. `src/features/zones/presentation/*`: Añadir botón **"Ver detalle"** en cada zona que invoque `GET /zones/:id` y muestre tarjeta con ID, nombre, `createdAt` y `updatedAt`. Soportar prop `canCreateZone?: boolean | undefined` (ocultando `<ZoneForm />` cuando sea `false`).
  5. `src/features/orders/presentation/components/OrderManagementView.tsx`: Soportar prop `canCreateOrder?: boolean | undefined` (ocultando `<OrderForm />` para el rol `repartidor`).

#### Subagente `W3`: `Routes, Planning & Route Operations Implementer`
- **Tipo de subagente:** `self`
- **Propiedad exclusiva de archivos:** `src/features/routes/**`
- **Endpoints que debe implementar (7/7):**
  1. `POST /route-plans` (con header `Idempotency-Key: <uuid>`)
  2. `GET /routes` (filtros `serviceDate`, `zoneId`, `limit`, `offset`)
  3. `GET /routes/:id` (detalle con `stops`)
  4. `PUT /routes/:id/stop-order` (reordenar `orderIds`)
  5. `POST /routes/:id/cancel` (cancelar ruta `planificada` o `asignada`)
  6. `POST /route-moves` (mover `orderId` a `destinationRouteId`)
  7. `POST /late-order-placements` (con header `Idempotency-Key: <uuid>`)
- **Estructura de archivos a crear:**
  - `domain/route.ts` y `domain/routeGateway.ts`
  - `application/routeUseCases.ts`
  - `infrastructure/http/httpRouteGateway.ts` y `response.ts`
  - `presentation/hooks/useRoutes.ts`, `components/RouteManagementView.tsx` y `styles/routes.css` (con paneles para Planificación Automática, Pedido Tardío, Listado de Rutas, Detalle de Paradas con botones Subir/Bajar + Guardar Orden, Mover Parada a otra ruta y Cancelar Ruta).

#### Subagente `W4`: `Couriers, Assignments & Deliveries Execution Implementer`
- **Tipo de subagente:** `self`
- **Propiedad exclusiva de archivos:** `src/features/couriers/**` y `src/features/deliveries/**`
- **Endpoints que debe implementar (8/8):**
  1. `POST /couriers`
  2. `GET /couriers`
  3. `PATCH /couriers/:id/availability`
  4. `POST /courier-assignments`
  5. `GET /couriers/:id/route`
  6. `GET /delivery-orders/:id`
  7. `POST /delivery-status-changes` (con header `Idempotency-Key: <uuid>` y `expectedVersion: string`)
  8. `POST /route-completions`
- **Estructura de archivos a crear:**
  - `src/features/couriers/{domain,application,infrastructure/http,presentation}/*` (`CourierFleetDispatchView.tsx`)
  - `src/features/deliveries/{domain,application,infrastructure/http,presentation}/*` (`DeliveryExecutionView.tsx`, sincronizando automáticamente `version` desde `GET /delivery-orders/:id` antes de ejecutar `POST /delivery-status-changes`).

---

### Ola 3: Integración en Composition Root (`src/bootstrap/*` — Secuencial)

- **Archivos a modificar:** `src/bootstrap/compose-use-cases.ts`, `src/bootstrap/app.tsx`, `src/bootstrap/styles.css`.
- Conectar `FetchHttpClient` con `authTokenStorage`, renderizar `<AuthView />` cuando no haya sesión y `<SessionBar />` + pestañas según el rol cuando esté autenticado:
  - `personal`: Zonas, Pedidos, Rutas y Operaciones, Flota y Despacho, Ejecución de Entregas, Usuarios (Admin).
  - `repartidor`: Mi Hoja de Ruta y Entregas, Rutas, Pedidos (solo lectura), Zonas (solo lectura).
  - `cliente`: Mis Pedidos, Zonas de Cobertura (solo lectura).

---

### Ola 4: Subagentes Auditores de Calidad y Paridad (En Paralelo)

1. **Subagente `QA-1` (`Clean Architecture & TypeScript Strictness Auditor`):** Verifica pureza de `domain`/`application`, cero `any`, y que `npm run typecheck` y `npm run build` pasen con código `0`.
2. **Subagente `QA-2` (`27-Endpoint Contract & RBAC Parity Auditor`):** Verifica los 27 endpoints, métodos HTTP, `Idempotency-Key` en los 3 endpoints idempotentes, `expectedVersion` como `string`, y restricciones RBAC.
3. **Subagente `QA-3` (`UI/UX, Accessibility & Spanish Copy Auditor`):** Verifica uso de `src/shared/ui`, `tokens.css`, accesibilidad ARIA, español con tildes/`ñ` y ausencia de `window.alert`.

---

### Ola 5: Preparación del Entorno Local, Prueba E2E en Vivo y Apagado Limpio

1. **Levantar PostgreSQL y Migraciones `001..006` en `../db-proyecto`:**
   ```powershell
   Push-Location "c:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\db-proyecto"
   docker compose up -d --wait postgres
   docker compose exec -T postgres sh /workspace/database/scripts/migrate.sh
   docker compose exec -T postgres psql -X -v ON_ERROR_STOP=1 -U logistica_admin -d logistica -f /workspace/database/seeds/demo.sql
   Pop-Location
   ```
2. **Sembrar Credenciales Scrypt en la Base Local (sin modificar archivos de `db-proyecto`):**
   - Generar hashes con `ScryptPasswordHasher` (`scrypt$<saltHex>$<keyHex>`) y actualizar en PostgreSQL local:
     - `admin@logistica.local` / `Admin1234!` (`role = 'personal'`, `id = 30000000-0000-4000-8000-000000000001`)
     - `repartidor1@logistica.local` / `Repartidor1234!` (`role = 'repartidor'`, `id = 30000000-0000-4000-8000-000000000002`, vinculado a `courierId = 40000000-0000-4000-8000-000000000001`)
     - `repartidor2@logistica.local` / `Repartidor1234!` (`role = 'repartidor'`, `id = 30000000-0000-4000-8000-000000000003`, vinculado a `courierId = 40000000-0000-4000-8000-000000000002`)
     - `cliente@logistica.local` / `Cliente1234!` (`role = 'cliente'`, `id = 30000000-0000-4000-8000-000000000004`)
   - Actualizar `delivery_date` de los pedidos pendientes de demostración a la fecha actual (`America/Guayaquil`) para permitir planificación inmediata.
3. **Correr Backend (`:3000`) y Frontend (`:5173`) y Verificar el Sistema en Vivo:**
   - Probar extremo a extremo los 3 roles y los 27 endpoints verificando 0 errores en consola y 0 errores HTTP inesperados.
4. **Detener el Sistema al Finalizar:**
   - Matar los procesos de servidor de Backend (`:3000`) y Frontend (`:5173`) dejando los puertos libres (manteniendo el contenedor `postgres` activo con los datos listos).
5. **Entregar al Usuario los Comandos e Instrucciones Concretas para Prueba Manual Local.**
