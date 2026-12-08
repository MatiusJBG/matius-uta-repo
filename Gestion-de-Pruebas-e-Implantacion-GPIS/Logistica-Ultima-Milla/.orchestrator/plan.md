# Plan Maestro de Ejecución para Agente Orquestador — Frontend Completo (`GPIS Última Milla`)

> [!IMPORTANT]
> **Propósito de este Documento:**
> Este documento es un **Playbook Maestro de Orquestación Auto-Contenido** diseñado para ser entregado a un **Agente Orquestador en una conversación nueva** (junto con el comando `/goal`). Contiene el contexto completo del sistema, el contrato exacto de los **27 endpoints del Backend**, las brechas actuales del Frontend, la división de trabajo en **olas de subagentes paralelos** (investigadores, implementadores y auditores de calidad), y el protocolo exacto para preparar el entorno, correr el sistema en vivo, probar todos los flujos sin errores, **detener los servidores al finalizar** y entregar al usuario las instrucciones de prueba manual.

---

## 0. Prompt de Arranque para Copiar y Pegar en la Otra Conversación

Copia y pega el siguiente bloque en la nueva conversación del Agente Orquestador:

```text
/goal Actúa como Principal Software Architect y Agente Orquestador. Lee íntegramente el archivo:
c:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\PLAN_ORQUESTADOR_FRONTEND.md

Tu misión es ejecutar ese plan de principio a fin (Olas 0 a 5) delegando en subagentes paralelos según las fronteras de propiedad de archivos definidas:
1. Modifica ÚNICAMENTE el repositorio Frontend (`GPIS-proyecto-final-ultima-milla-frontend`). No modifiques ningún archivo rastreado del Backend ni del paquete `db-proyecto`.
2. Implementa los módulos y vistas necesarios para que el Frontend consuma y opere correctamente los 27 endpoints reales del Backend en `develop` (incluyendo Auth JWT, RBAC de 3 roles, Zonas, Pedidos, Planificación y Operaciones de Ruta, Flota/Asignaciones y Ejecución de Entregas).
3. Ejecuta la ola de Subagentes Auditores de Calidad (Clean Architecture, TypeScript estricto con 0 errores en `typecheck` y `build`, paridad de los 27 endpoints y UX/Accesibilidad).
4. Prepara el entorno local (PostgreSQL en Docker con migraciones 001..006 y semilla de usuarios con credenciales Scrypt para los 3 roles), levanta el Backend (`localhost:3000`) y el Frontend (`127.0.0.1:5173`), verifica el funcionamiento completo del sistema de extremo a extremo sin errores, y una vez verificado DETÉN los servidores de Backend y Frontend para dejar los puertos libres.
5. Finalmente, entrégame los comandos concretos, credenciales de prueba y guía paso a paso para probar todo el sistema manualmente en local.
```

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

```mermaid
flowchart TD
    subgraph OLA_0["Ola 0: Investigación Rápida en Paralelo (Read-Only)"]
        R1["Subagente R1 (research)<br/>Inspección de Baseline Frontend"]
        R2["Subagente R2 (research)<br/>Verificación de Contratos Backend y Docker"]
    end

    subgraph OLA_1["Ola 1: Infraestructura HTTP Base (Secuencial)"]
        F0["Coordinador / Subagente F0<br/>src/shared/infrastructure/http/httpClient.ts"]
    end

    subgraph OLA_2["Ola 2: Implementación Paralela de Features (4 Subagentes Sin Colisión)"]
        W1["Subagente W1 (self)<br/>src/features/auth/**<br/>(6 endpoints: Health + Auth)"]
        W2["Subagente W2 (self)<br/>src/features/zones/** + src/features/orders/**<br/>(6 endpoints: Zones + Orders + RBAC)"]
        W3["Subagente W3 (self)<br/>src/features/routes/**<br/>(7 endpoints: Planificación y Operaciones de Ruta)"]
        W4["Subagente W4 (self)<br/>src/features/couriers/** + src/features/deliveries/**<br/>(8 endpoints: Flota, Asignación y Entregas)"]
    end

    subgraph OLA_3["Ola 3: Integración en Composition Root (Secuencial)"]
        INT["Coordinador<br/>src/bootstrap/compose-use-cases.ts<br/>src/bootstrap/app.tsx<br/>src/bootstrap/styles.css"]
    end

    subgraph OLA_4["Ola 4: Auditoría de Calidad y Paridad en Paralelo"]
        QA1["Subagente QA-1 (research)<br/>Auditor Clean Architecture & TS Strict"]
        QA2["Subagente QA-2 (research)<br/>Auditor Paridad 27 Endpoints & RBAC"]
        QA3["Subagente QA-3 (research)<br/>Auditor UX, Accesibilidad & Español UTF-8"]
    end

    subgraph OLA_5["Ola 5: Entorno Local, Prueba E2E en Vivo y Cierre"]
        E2E["Coordinador + Subagente Browser<br/>1. Levantar Docker Postgres + Migraciones 001..006<br/>2. Sembrar 4 Usuarios con Scrypt<br/>3. Levantar Backend (:3000) y Frontend (:5173)<br/>4. Probar Flujos de los 3 Roles y 27 Endpoints<br/>5. DETENER Backend y Frontend<br/>6. Entregar Guía Manual al Usuario"]
    end

    R1 --> F0
    R2 --> F0
    F0 --> W1 & W2 & W3 & W4
    W1 & W2 & W3 & W4 --> INT
    INT --> QA1 & QA2 & QA3
    QA1 & QA2 & QA3 --> E2E
```

---

### Ola 0: Investigación Previa de Confirmación (Subagentes `research` en Paralelo)

Antes de escribir código, el Orquestador puede lanzar (o verificar directamente) dos lecturas rápidas:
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
     - Añadir soporte para proveedor de token de acceso y manejador de `401`:
       ```ts
       export interface HttpClientAuthConfig {
         getAccessToken?: (() => string | null) | undefined;
         onUnauthorized?: (() => void) | undefined;
       }
       ```
     - Añadir métodos `setAccessTokenProvider(fn: (() => string | null) | undefined): void` y `setUnauthorizedHandler(fn: (() => void) | undefined): void`.
     - En `request<T>`: si `this.getAccessToken?.()` devuelve un token no vacío y no existe `headers['Authorization']`, asignar `headers['Authorization'] = `Bearer ${token}``.
     - Si `!response.ok` y `response.status === 401` y el endpoint no es `/auth/login` ni `/auth/register`, invocar `this.onUnauthorized?.()` antes de lanzar `HttpError`.
     - Implementar `public async patch<T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T>` llamando a `this.request<T>(endpoint, { ...options, method: 'PATCH', body })`.
- **Verificación de `F0`:** `npm run typecheck` debe pasar sin errores.

---

### Ola 2: Implementación Paralela de Features (4 Subagentes `self` en Paralelo)

> [!CAUTION]
> **Regla Cardinal de Propiedad de Archivos en la Ola 2:**
> Ningún subagente `W1..W4` puede tocar `src/bootstrap/*` ni `src/shared/*`. Cada uno trabaja exclusivamente dentro de su carpeta `src/features/<su-modulo>/**`.

---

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
  - `src/features/auth/domain/authUser.ts`:
    - Interfaces `AuthUser`, `AuthSession`, `LoginInput`, `RegisterCustomerInput`, `CreateManagedUserInput`, `HealthStatus`.
    - Funciones puras `validateLoginInput`, `validateRegisterCustomerInput`, `validateCreateManagedUserInput` (valida email `1..254`, password `8..128`, rol en `'admin' | 'repartidor' | 'cliente'`, `displayName` máx `120`).
  - `src/features/auth/domain/authGateway.ts`:
    - Interfaz `AuthGateway` con `checkHealth()`, `login(input)`, `registerCustomer(input)`, `getCurrentUser()`, `logout()`, `createManagedUser(input)`.
  - `src/features/auth/application/authUseCases.ts`:
    - Clases `CheckHealthUseCase`, `LoginUseCase`, `RegisterCustomerUseCase`, `GetCurrentUserUseCase`, `LogoutUseCase`, `CreateManagedUserUseCase` e interfaz `AuthUseCases`.
  - `src/features/auth/infrastructure/http/authTokenStorage.ts`:
    - Persistencia de token JWT en `localStorage` bajo la clave `'gpis_ultima_milla_jwt'` (`getToken()`, `setToken(token)`, `clearToken()`).
  - `src/features/auth/infrastructure/http/httpAuthGateway.ts`:
    - Implementación de `AuthGateway` usando `HttpClient` con validación de contratos en tiempo de ejecución.
  - `src/features/auth/presentation/hooks/useAuth.ts`:
    - Maneja hidratación inicial con `GET /auth/me` si existe token guardado, estado `status: 'loading' | 'authenticated' | 'unauthenticated'`, `user: AuthUser | null`, `healthStatus: 'checking' | 'online' | 'offline'`, y acciones `login`, `registerCustomer`, `logout`, `refreshMe`, `createManagedUser`.
  - `src/features/auth/presentation/components/AuthView.tsx`:
    - Pantalla de acceso con pestañas **"Iniciar sesión"** (`POST /auth/login`) y **"Registrarse como cliente"** (`POST /auth/register`).
    - Badge en vivo del estado del servidor (`GET /health`) con botón de reintento.
    - Bloque de **"Cuentas de prueba rápida (Entorno Local)"** con 4 botones que rellenan automáticamente las credenciales locales (`Admin / Personal`, `Repartidor Demo 1`, `Repartidor Demo 2`, `Cliente Demo`) para agilizar las pruebas manuales.
  - `src/features/auth/presentation/components/SessionBar.tsx`:
    - Barra superior de sesión activa mostrando `displayName || email`, insignia del rol (`Administrador`, `Repartidor`, `Cliente`), `courierId` si es repartidor, estado de `GET /health`, botón **"Verificar perfil (/auth/me)"** y botón **"Cerrar sesión"** (`POST /auth/logout`).
  - `src/features/auth/presentation/components/AdminUserManagementView.tsx`:
    - Vista exclusiva para `personal` (`admin`) que consume `POST /auth/users` permitiendo crear cuentas con rol `'admin' | 'repartidor' | 'cliente'`, mostrando el historial de usuarios creados en la sesión y sus UUIDs.
  - `src/features/auth/presentation/styles/auth.css` y barriles `index.ts`.
- **Criterios de Aceptación de `W1`:**
  - [ ] Cero imports de React o HTTP en `domain/` y `application/`.
  - [ ] Compatible con `exactOptionalPropertyTypes: true` y `verbatimModuleSyntax: true`.

---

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
  1. **`src/features/zones/domain/zoneRepository.ts`:**
     - Añadir `getById(id: string): Promise<Zone | null>;`.
  2. **`src/features/zones/application/getZoneByIdUseCase.ts` (Nuevo):**
     - Validar que `id` sea un UUID válido y delegar en `zoneRepository.getById(id)`. Exportarlo en `application/index.ts` y `features/zones/index.ts`.
  3. **`src/features/zones/infrastructure/http/httpZoneRepository.ts`:**
     - En `getAll()`: soportar `{ items: Zone[] }` (que es el formato real que devuelve `GET /zones` en el backend unificado), además de arreglos directos, `{ data }` y `{ zones }`.
     - Implementar `getById(id: string): Promise<Zone | null>` llamando a `GET /zones/${encodeURIComponent(id)}` (retornando `null` si `HttpError.status === 404`).
  4. **`src/features/zones/presentation/hooks/useZones.ts`, `ZoneList.tsx`, `ZoneManagementView.tsx`, `zones.css`:**
     - Aceptar props `httpClient?: HttpClient | undefined` y `canCreateZone?: boolean | undefined` (por defecto `true`).
     - En `useZones`: añadir estado `selectedZone: Zone | null`, `isLoadingDetail: boolean`, `detailError: string | null` y acción `inspectZone(id: string)` / `clearSelectedZone()` que ejecuta `GetZoneByIdUseCase` (`GET /zones/:id`).
     - En `ZoneList.tsx`: añadir botón **"Ver detalle"** en cada zona que invoque `onSelectZone(zone.id)`.
     - En `ZoneManagementView.tsx`:
       - Mostrar tarjeta/panel de **Detalle de Zona (`GET /zones/:id`)** cuando `selectedZone` esté activo (mostrando ID, nombre, `createdAt` UTC, `updatedAt` UTC y botón "Cerrar detalle").
       - Si `canCreateZone === false` (roles `cliente` y `repartidor`), ocultar `<ZoneForm />` y mostrar aviso informativo de consulta de cobertura.
  5. **`src/features/orders/presentation/components/OrderManagementView.tsx`:**
     - Aceptar prop opcional `canCreateOrder?: boolean | undefined` (por defecto `true`).
     - Si `canCreateOrder === false` (rol `repartidor`), ocultar la columna de `<OrderForm />` para que el repartidor solo consulte el listado y detalle de pedidos sin recibir `403 FORBIDDEN`.
- **Criterios de Aceptación de `W2`:**
  - [ ] `GET /zones` funciona con `{ items: [...] }`.
  - [ ] `GET /zones/:id` se invoca desde el botón "Ver detalle" en la lista de zonas.
  - [ ] No se rompe ninguna firma existente de `OrderManagementView` ni `ZoneManagementView`.

---

#### Subagente `W3`: `Routes, Planning & Route Operations Implementer`
- **Tipo de subagente:** `self`
- **Propiedad exclusiva de archivos:** `src/features/routes/**`
- **Endpoints que debe implementar (7/7):**
  1. `POST /route-plans` (con header `Idempotency-Key: <uuid>`)
  2. `GET /routes` (con filtros `serviceDate`, `zoneId`, `limit`, `offset`)
  3. `GET /routes/:id` (detalle de ruta con `stops`)
  4. `PUT /routes/:id/stop-order` (reordenar `orderIds`)
  5. `POST /routes/:id/cancel` (cancelar ruta `planificada` o `asignada`)
  6. `POST /route-moves` (mover parada `orderId` a `destinationRouteId`)
  7. `POST /late-order-placements` (con header `Idempotency-Key: <uuid>`)
- **Estructura de archivos a crear:**
  - `src/features/routes/domain/route.ts`:
    - Tipos `RouteStatus`, `StopOrderStatus`, `RouteSummary`, `RouteStop`, `RouteDetail`, `RouteFilters`, `PlanRoutesInput`, `PlanRoutesResult`, `ReorderStopsInput`, `MoveOrderInput`, `MoveOrderResult`, `CancelRouteResult`, `LateOrderPlacementInput`, `LateOrderPlacementResult`.
    - Validadores puros: `validatePlanRoutesInput`, `validateReorderStopsInput`, `validateMoveOrderInput`, `validateLateOrderPlacementInput`.
  - `src/features/routes/domain/routeGateway.ts`:
    - Puerto `RouteGateway` con los 7 métodos: `planRoutes`, `getRoutes`, `getRouteById`, `reorderStops`, `cancelRoute`, `moveOrder`, `placeLateOrder`.
  - `src/features/routes/application/routeUseCases.ts`:
    - Los 7 casos de uso (`PlanRoutesUseCase`, `GetRoutesUseCase`, `GetRouteByIdUseCase`, `ReorderRouteStopsUseCase`, `CancelRouteUseCase`, `MoveOrderUseCase`, `PlaceLateOrderUseCase`) generando automáticamente `crypto.randomUUID()` cuando `idempotencyKey` no sea provisto.
  - `src/features/routes/infrastructure/http/httpRouteGateway.ts` y `response.ts`:
    - Implementación HTTP exacta contra los 7 endpoints.
    - Asegurar que `capacityLimit` se envíe como `number` entero (`Number(capacityLimit)`) y que `Idempotency-Key` se envíe en las cabeceras de `POST /route-plans` y `POST /late-order-placements`.
  - `src/features/routes/presentation/hooks/useRoutes.ts`, `components/RouteManagementView.tsx` y `styles/routes.css`:
    - Recibe `useCases: RouteUseCases`, `zones: Zone[]`, `pendingOrders?: Order[] | undefined` y `isAdmin: boolean` (`role === 'personal'`).
    - **Sección 1 (Solo Admin): Barra de Operaciones de Planificación:**
      - Tarjeta **Generar Plan de Rutas (`POST /route-plans`)**: `serviceDate` (`YYYY-MM-DD`) + `capacityLimit` (entero, ej. `4`) $\rightarrow$ muestra las rutas creadas (`routeIds`) y refresca la lista.
      - Tarjeta **Insertar Pedido Tardío (`POST /late-order-placements`)**: selector de pedido pendiente (o input UUID `orderId`) + `capacityLimit` $\rightarrow$ muestra alerta de éxito si `status === 'asignado_a_ruta'` (con enlace a `routeId`) o alerta de advertencia si devuelve `reason === 'NO_AVAILABLE_COURIER'`.
    - **Sección 2: Filtros y Listado de Rutas (`GET /routes`):**
      - Filtros por `serviceDate`, `zoneId` y límite de página, botón de refresco, tarjetas de ruta con estado (`planificada`, `asignada`, `en_curso`, `completada`, `cancelada`), ocupación (`occupiedSlots / capacityLimit`), zona y botón **"Inspeccionar paradas"**.
    - **Sección 3: Panel de Detalle y Operaciones de la Ruta Seleccionada (`GET /routes/:id`):**
      - Muestra metadatos completos de la ruta y la lista ordenada de paradas (`stops`).
      - **Botón "Cancelar Ruta" (`POST /routes/:id/cancel`)**: visible para Admin cuando `route.status` es `'planificada'` o `'asignada'` y ninguna parada ha sido recogida.
      - **Reordenamiento de Paradas (`PUT /routes/:id/stop-order`)**: botones $\uparrow$ (Subir) y $\downarrow$ (Bajar) en cada parada activa cuando la ruta es editable (`planificada`/`asignada`), más botón **"Guardar nuevo orden de paradas"**.
      - **Reubicación de Parada a Otra Ruta (`POST /route-moves`)**: en cada parada en estado `asignado_a_ruta`, selector de ruta destino compatible (misma zona y fecha, con cupo disponible) + botón **"Mover pedido"**.

---

#### Subagente `W4`: `Couriers, Assignments & Deliveries Execution Implementer`
- **Tipo de subagente:** `self`
- **Propiedad exclusiva de archivos:** `src/features/couriers/**` y `src/features/deliveries/**`
- **Endpoints que debe implementar (8/8):**
  - Módulo `couriers` (5 endpoints):
    1. `POST /couriers`
    2. `GET /couriers`
    3. `PATCH /couriers/:id/availability`
    4. `POST /courier-assignments`
    5. `GET /couriers/:id/route`
  - Módulo `deliveries` (3 endpoints):
    6. `GET /delivery-orders/:id`
    7. `POST /delivery-status-changes` (con header `Idempotency-Key: <uuid>` y `expectedVersion: string`)
    8. `POST /route-completions`
- **Estructura de archivos a crear en `src/features/couriers/**`:**
  - `domain/courier.ts` y `domain/courierGateway.ts`:
    - `Courier`: `{ id, displayName, maxOrdersPerTrip, isEnabled, isAvailable, createdAt, updatedAt }`
    - `ActiveCourierRouteStop`: `{ orderId, position, deliveryAddress, deliveryTime, status }`
    - `ActiveCourierRoute`: `{ routeId, zoneId, serviceDate, status: 'asignada' | 'en_curso', stops: ActiveCourierRouteStop[] }`
    - `CreateCourierInput`: `{ displayName: string; maxOrdersPerTrip: number }`
    - `AssignCourierInput`: `{ routeId: string; courierId: string }`
    - `CourierGateway`: `createCourier`, `getCouriers(filters?)`, `updateAvailability(courierId, isAvailable)`, `assignRoute(input)`, `getActiveRoute(courierId)`.
  - `application/courierUseCases.ts`: los 5 casos de uso + interfaz `CourierUseCases`.
  - `infrastructure/http/httpCourierGateway.ts`: implementación exacta de los 5 endpoints (`GET /couriers` usa query `?available=true|false&limit=...&offset=...`; `PATCH /couriers/:id/availability` usa `httpClient.patch`; `GET /couriers/:id/route` lee `{ item: ActiveCourierRoute | null }`).
  - `presentation/components/CourierFleetDispatchView.tsx` y `styles/couriers.css`:
    - Vista de administración (`personal`):
      1. **Alta de Repartidor (`POST /couriers`)**: `displayName` y `maxOrdersPerTrip`.
      2. **Catálogo de Flota (`GET /couriers`)**: filtro `Todos` / `Solo disponibles (available=true)` / `No disponibles (available=false)`, switch/botón en cada fila para cambiar `isAvailable` (`PATCH /couriers/:id/availability`) y botón **"Ver hoja de ruta activa"** (`GET /couriers/:id/route`).
      3. **Asignación de Ruta a Repartidor (`POST /courier-assignments`)**: selector de ruta en estado `planificada` (cargada desde `RouteGateway.getRoutes` o prop) + selector de repartidor disponible $\rightarrow$ ejecuta `POST /courier-assignments`.
- **Estructura de archivos a crear en `src/features/deliveries/**`:**
  - `domain/delivery.ts` y `domain/deliveryGateway.ts`:
    - `DeliveryOrder`: `{ orderId: string; routeId: string | null; status: OrderStatus; version: string; deliveredAt: string | null; updatedAt: string }`
    - `DeliveryTransitionStatus = 'recogido' | 'en_camino' | 'entregado'`
    - `ChangeDeliveryStatusInput`: `{ orderId: string; newStatus: DeliveryTransitionStatus; expectedVersion: string; idempotencyKey?: string | undefined }`
    - `ChangeDeliveryStatusResult`: `{ orderId: string; status: OrderStatus; version: string }`
    - `CompleteRouteResult`: `{ routeId: string; status: 'completada' }`
    - Función pura `getNextAllowedDeliveryStatus(current: OrderStatus): DeliveryTransitionStatus | null` (`'asignado_a_ruta' -> 'recogido'`, `'recogido' -> 'en_camino'`, `'en_camino' -> 'entregado'`, otros `-> null`).
  - `application/deliveryUseCases.ts`:
    - `GetDeliveryOrderUseCase` (`GET /delivery-orders/:id`)
    - `ChangeDeliveryStatusUseCase` (`POST /delivery-status-changes`): si `expectedVersion` no fue provisto o se solicita sincronización automática, consulta primero `GET /delivery-orders/:id` para obtener `version` actual (como `string` decimal) y luego envía `POST /delivery-status-changes` con `Idempotency-Key: crypto.randomUUID()`.
    - `CompleteRouteUseCase` (`POST /route-completions`).
  - `infrastructure/http/httpDeliveryGateway.ts`: implementación HTTP exacta de los 3 endpoints.
  - `presentation/components/DeliveryExecutionView.tsx` y `styles/deliveries.css`:
    - Funciona tanto para el rol **`repartidor`** (usando automáticamente su `user.courierId`) como para **`personal`** (permitiendo elegir un repartidor del selector o ingresar un `courierId`).
    - **Panel de Estado del Repartidor:** muestra su disponibilidad actual y permite alternarla con `PATCH /couriers/:id/availability`.
    - **Panel de Hoja de Ruta Activa (`GET /couriers/:id/route`):**
      - Muestra `routeId`, `serviceDate`, `zoneId` y `status` (`asignada` o `en_curso`).
      - Lista cada parada ordenada por `position`. Para cada parada:
        - Sincroniza y muestra los datos de `GET /delivery-orders/:id` (`version`, `status`, `deliveredAt`, `updatedAt`).
        - Muestra el botón de acción para avanzar al siguiente estado (`"1. Marcar Recogido"`, `"2. Marcar En Camino"`, `"3. Marcar Entregado"`) ejecutando `POST /delivery-status-changes` con `expectedVersion` y actualizando la ruta y la versión.
      - **Botón "Completar Ruta" (`POST /route-completions`)**: se activa cuando la ruta está en `en_curso` y todas las paradas están en `entregado`.
    - **Inspector Individual de Orden de Entrega (`GET /delivery-orders/:id`)**: buscador por `orderId` (o selector rápido de pedidos) que permite consultar el registro de entrega (`version`, `routeId`, `status`, `deliveredAt`) y disparar transiciones manuales si corresponde.

---

### Ola 3: Integración en Composition Root (`src/bootstrap/*` — Secuencial por el Coordinador)

- **Archivos a modificar:**
  - `src/bootstrap/compose-use-cases.ts`
  - `src/bootstrap/app.tsx`
  - `src/bootstrap/styles.css`
- **Responsabilidades:**
  1. Instanciar un único `FetchHttpClient` conectado a `authTokenStorage.getToken` y al handler de `401` que limpia la sesión.
  2. Componer todos los módulos (`authUseCases`, `zoneUseCases`, `orderUseCases`, `routeUseCases`, `courierUseCases`, `deliveryUseCases`).
  3. Cuando el usuario no está autenticado (`status === 'unauthenticated'`), mostrar `<AuthView />`.
  4. Cuando el usuario está autenticado (`status === 'authenticated'`), mostrar `<SessionBar />` y la navegación por pestañas sincronizada con `?tab=...` según el rol:
     - **Rol `personal` (`admin`):**
       - `zones` — Zonas (`GET /zones`, `POST /zones`, `GET /zones/:id`)
       - `orders` — Pedidos (`GET /orders`, `POST /orders`, `GET /orders/:id`)
       - `routes` — Rutas y Operaciones (`POST /route-plans`, `GET /routes`, `GET /routes/:id`, `PUT /routes/:id/stop-order`, `POST /routes/:id/cancel`, `POST /route-moves`, `POST /late-order-placements`)
       - `fleet` — Flota y Despacho (`POST /couriers`, `GET /couriers`, `PATCH /couriers/:id/availability`, `POST /courier-assignments`, `GET /couriers/:id/route`)
       - `deliveries` — Ejecución de Entregas (`GET /couriers/:id/route`, `GET /delivery-orders/:id`, `POST /delivery-status-changes`, `POST /route-completions`)
       - `users` — Usuarios y Sistema (`POST /auth/users`, `GET /auth/me`, `GET /health`)
     - **Rol `repartidor`:**
       - `deliveries` (pestaña predeterminada) — Mi Hoja de Ruta y Entregas (`PATCH /couriers/:id/availability`, `GET /couriers/:id/route`, `GET /delivery-orders/:id`, `POST /delivery-status-changes`, `POST /route-completions`)
       - `routes` — Consulta de Rutas (`GET /routes`, `GET /routes/:id`)
       - `orders` — Consulta de Pedidos (`GET /orders`, `GET /orders/:id`, con `canCreateOrder={false}`)
       - `zones` — Consulta de Zonas (`GET /zones`, `GET /zones/:id`, con `canCreateZone={false}`)
     - **Rol `cliente`:**
       - `orders` (pestaña predeterminada) — Mis Pedidos (`POST /orders`, `GET /orders`, `GET /orders/:id`, con `canCreateOrder={true}`)
       - `zones` — Zonas de Cobertura (`GET /zones`, `GET /zones/:id`, con `canCreateZone={false}`)

---

### Ola 4: Subagentes Auditores de Calidad y Paridad (En Paralelo)

Una vez integrada la Ola 3 y antes de dar por cerrado el código, lanzar **3 subagentes `research` en paralelo** para auditar el trabajo:

1. **Subagente `QA-1` (`Clean Architecture & TypeScript Strictness Auditor`):**
   - Verifica que ningún archivo bajo `src/features/*/domain/**` o `src/features/*/application/**` importe React, DOM o `httpClient`.
   - Busca ocurrencias prohibidas de `: any`, `as any`, `window.alert`, `window.confirm`.
   - Verifica que `npm run typecheck` y `npm run build` terminen con código `0`.
2. **Subagente `QA-2` (`27-Endpoint Contract & RBAC Parity Auditor`):**
   - Cruza uno por uno los **27 endpoints** de la Tabla 2.2 contra `src/features/*/infrastructure/http/*.ts` y los componentes de presentación.
   - Verifica que:
     - `POST /route-plans`, `POST /late-order-placements` y `POST /delivery-status-changes` envíen la cabecera `'Idempotency-Key'`.
     - `POST /delivery-status-changes` envíe `expectedVersion` como `string` (`typeof expectedVersion === 'string'`).
     - `POST /route-plans` y `POST /late-order-placements` envíen `capacityLimit` como `number` entero.
     - `POST /courier-assignments` se llame con `{ routeId, courierId }`.
3. **Subagente `QA-3` (`UI/UX, Accessibility & Spanish Copy Auditor`):**
   - Verifica que todas las vistas usen los componentes de `src/shared/ui` (`Button`, `Card`, `Alert`, `TextInput`, `Select`, `EmptyState`, `Spinner`) y las variables CSS de `src/shared/ui/tokens.css`.
   - Verifica que todos los formularios tengan etiquetas accesibles (`label`), manejo de errores con `<Alert type="error">` y textos en español con ortografía correcta (tildes y `ñ`).

Si cualquiera de los 3 auditores reporta un hallazgo, el Orquestador debe corregirlo inmediatamente y volver a correr `npm run typecheck` y `npm run build`.

---

### Ola 5: Preparación del Entorno Local, Ejecución en Vivo, Verificación E2E y Apagado Limpio

Una vez aprobada la Ola 4, el Orquestador debe ejecutar esta secuencia completa:

#### Paso 5.1: Verificar/Levantar Docker y PostgreSQL (`db-proyecto`)
```powershell
Push-Location "c:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\db-proyecto"
docker compose up -d --wait postgres
docker compose exec -T postgres sh /workspace/database/scripts/migrate.sh
docker compose exec -T postgres psql -X -v ON_ERROR_STOP=1 -U logistica_admin -d logistica -f /workspace/database/seeds/demo.sql
Pop-Location
```
*(Nota: Si Docker Desktop no está corriendo, iniciarlo con `Start-Process "C:\Program Files\Docker\Docker\Docker Desktop.exe"` y esperar a que `docker info` responda).*

#### Paso 5.2: Sembrar Credenciales Scrypt para los 4 Usuarios de Prueba en la BD Local
Como `demo.sql` inserta `demo-personal`, `demo-repartidor-1` y `demo-repartidor-2` con `email = NULL` y `password_hash = NULL` (y no debemos modificar `demo.sql` en disco para no alterar el hash SHA-256 de `.ci/database-package.json`), ejecutar un comando one-liner desde `GPIS-proyecto-final-ultima-milla-backend` que use `ScryptPasswordHasher` (o `node:crypto.scryptSync`) y `docker compose exec -T postgres psql` para configurar en la base local:

| Rol | Correo (`email`) | Contraseña | `app_users.id` | `couriers.id` vinculado |
| :--- | :--- | :--- | :--- | :--- |
| **Admin (`personal`)** | `admin@logistica.local` | `Admin1234!` | `30000000-0000-4000-8000-000000000001` | `null` |
| **Repartidor 1 (`repartidor`)** | `repartidor1@logistica.local` | `Repartidor1234!` | `30000000-0000-4000-8000-000000000002` | `40000000-0000-4000-8000-000000000001` (`Repartidor Demo 1`) |
| **Repartidor 2 (`repartidor`)** | `repartidor2@logistica.local` | `Repartidor1234!` | `30000000-0000-4000-8000-000000000003` | `40000000-0000-4000-8000-000000000002` (`Repartidor Demo 2`) |
| **Cliente (`cliente`)** | `cliente@logistica.local` | `Cliente1234!` | `30000000-0000-4000-8000-000000000004` | `null` |

Además, actualizar las fechas `delivery_date` de los pedidos pendientes de demostración en la base local a una fecha vigente ($\ge$ fecha actual en `America/Guayaquil`) o crear pedidos para la fecha actual para que la planificación de rutas y altas de pedidos funcionen de inmediato en las pruebas manuales.

#### Paso 5.3: Levantar Backend (`:3000`) y Frontend (`:5173`) en Segundo Plano
1. En `GPIS-proyecto-final-ultima-milla-backend`: lanzar `npm run dev` (`IsDaemon: true`) y verificar que escuche en `http://localhost:3000/health`.
2. En `GPIS-proyecto-final-ultima-milla-frontend`: lanzar `npm run dev` (`IsDaemon: true`) y verificar que escuche en `http://127.0.0.1:5173`.

#### Paso 5.4: Verificación Funcional E2E Completa en Vivo
Utilizando el subagente `browser` (y verificaciones sobre `http://127.0.0.1:5173`), comprobar que no existan errores en consola ni fallos de red y recorrer los flujos de los 3 roles:
1. **Flujo Público y Cliente (`cliente@logistica.local` / registro nuevo):**
   - Verificar indicador `GET /health` en pantalla de login.
   - Registrar un nuevo cliente (`POST /auth/register`) o iniciar sesión con `cliente@logistica.local` (`POST /auth/login`, `GET /auth/me`).
   - Consultar zonas (`GET /zones`) y ver el detalle de una zona (`GET /zones/:id`).
   - Crear un pedido (`POST /orders`), listar sus pedidos (`GET /orders`) y ver el detalle del pedido (`GET /orders/:id`).
   - Cerrar sesión (`POST /auth/logout`).
2. **Flujo Administrador (`admin@logistica.local`):**
   - Iniciar sesión (`POST /auth/login`).
   - Crear una nueva zona (`POST /zones`) y consultar su detalle (`GET /zones/:id`).
   - Crear pedidos para hoy (`POST /orders`).
   - En **Rutas y Operaciones**:
     - Generar planificación automática (`POST /route-plans`) para la fecha de hoy.
     - Consultar rutas (`GET /routes`) e inspeccionar una ruta (`GET /routes/:id`).
     - Reordenar las paradas de la ruta (`PUT /routes/:id/stop-order`).
     - Mover un pedido entre dos rutas (`POST /route-moves`) o insertar un pedido tardío (`POST /late-order-placements`).
     - Probar la cancelación de una ruta secundaria (`POST /routes/:id/cancel`).
   - En **Flota y Despacho**:
     - Registrar un repartidor (`POST /couriers`), listar repartidores (`GET /couriers`), alternar su disponibilidad (`PATCH /couriers/:id/availability`) y asignar una ruta `planificada` a `Repartidor Demo 1` (`POST /courier-assignments`).
   - En **Usuarios (Admin)**:
     - Crear un usuario mediante `POST /auth/users`.
   - Cerrar sesión (`POST /auth/logout`).
3. **Flujo Repartidor (`repartidor1@logistica.local`):**
   - Iniciar sesión (`POST /auth/login`).
   - En **Mi Hoja de Ruta y Entregas**:
     - Consultar su ruta activa (`GET /couriers/:id/route`) y el estado de entrega/versión de cada parada (`GET /delivery-orders/:id`).
     - Avanzar cada parada por los 3 estados (`recogido` $\rightarrow$ `en_camino` $\rightarrow$ `entregado`) vía `POST /delivery-status-changes` con `expectedVersion`.
     - Una vez entregadas todas las paradas, completar la ruta (`POST /route-completions`).
   - Cerrar sesión (`POST /auth/logout`).

#### Paso 5.5: Apagado Limpio de los Servidores (Obligatorio)
Una vez completada y verificada la prueba en vivo:
- **Detener** las tareas en segundo plano de `npm run dev` tanto del **Frontend** (`127.0.0.1:5173`) como del **Backend** (`localhost:3000`) usando `manage_task` (`kill`), verificando que los puertos `3000` y `5173` queden libres para que el usuario pueda levantarlos manualmente en sus propias terminales.
- Conservar el contenedor `postgres` de `db-proyecto` encendido con las migraciones y los usuarios de prueba listos.
- Asegurar que `git status` en `GPIS-proyecto-final-ultima-milla-backend` y `db-proyecto` no tenga modificaciones sobre archivos rastreados.

#### Paso 5.6: Entrega de Instrucciones Manuales al Usuario
Al finalizar, presentar al usuario:
1. Resumen de los módulos creados y matriz de los 27 endpoints verificados.
2. Comandos exactos en PowerShell para arrancar Base de Datos, Backend y Frontend en local.
3. Tabla de credenciales de acceso para los 3 roles (`admin@logistica.local`, `repartidor1@logistica.local`, `repartidor2@logistica.local`, `cliente@logistica.local`) y recorrido sugerido paso a paso para probar todo el sistema manualmente.
