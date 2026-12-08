# Ola 2 · Subagente W1 — `Auth, Session, Admin Users & Health Implementer`

Lee PRIMERO y en su totalidad: `C:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\.orchestrator\00-COMMON.md`

## Alcance de archivos (EXCLUSIVO)

Puedes crear/modificar **únicamente** archivos bajo:

`C:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\GPIS-proyecto-final-ultima-milla-frontend\src\features\auth\`

Nada de `src/shared/**`, `src/bootstrap/**`, otras features, ni configuración. Otros 3 subagentes trabajan en paralelo en `zones/orders`, `routes`, `couriers/deliveries`.

## Objetivo

Implementar la feature `auth` completa (Clean Architecture) que consume los 6 endpoints de Auth + Health, con una pantalla de acceso, barra de sesión y administración de usuarios.

## Archivos a crear

```
src/features/auth/index.ts
src/features/auth/domain/index.ts
src/features/auth/domain/authUser.ts
src/features/auth/domain/authGateway.ts
src/features/auth/application/index.ts
src/features/auth/application/authUseCases.ts
src/features/auth/infrastructure/http/index.ts
src/features/auth/infrastructure/http/authTokenStorage.ts
src/features/auth/infrastructure/http/httpAuthGateway.ts
src/features/auth/infrastructure/http/response.ts
src/features/auth/presentation/index.ts
src/features/auth/presentation/hooks/useAuth.ts
src/features/auth/presentation/components/AuthView.tsx
src/features/auth/presentation/components/SessionBar.tsx
src/features/auth/presentation/components/AdminUserManagementView.tsx
src/features/auth/presentation/styles/auth.css
```

## Contrato de integración (OBLIGATORIO — cópialo tal cual)

Está en la Sección 6.1 de `00-COMMON.md`. Nombres, tipos y firmas exactas. El composition root ya se escribirá contra ellos.

## Detalle funcional

### `domain/authUser.ts`
- Tipos: `AuthUser`, `AuthSession`, `HealthStatus = 'checking' | 'online' | 'offline'`, `AuthRole`, `PublicRole`, `LoginInput`, `RegisterCustomerInput`, `CreateManagedUserInput`.
- `HealthStatus` representa el estado de UI del badge de salud; el gateway devuelve `HealthStatus` ya resuelto (`'online'`/`'offline'`) **o** crea un tipo `HealthState = 'online' | 'offline'` en el gateway y el hook lo mapea. Mantén la coherencia: el `UseAuthResult.healthStatus` debe ser `'checking' | 'online' | 'offline'`.
- Validadores puros que devuelven `{ isValid: boolean; errors: Record<string, string> }` (o estructura equivalente documentada):
  - `validateLoginInput(input: { email: string; password: string })`
  - `validateRegisterCustomerInput(input: { email: string; password: string; displayName?: string | null | undefined })`
  - `validateCreateManagedUserInput(input: { email: string; password: string; role: string; displayName?: string | null | undefined })`
  - Reglas: email `1..254` con formato `x@y.z`; password `8..128`; `role` ∈ `'admin' | 'repartidor' | 'cliente'`; `displayName` ≤ 120 (vacío → `null`).
  - Mensajes en español con tildes.
- El type guard runtime `isAuthUser(value: unknown): value is AuthUser` puede vivir aquí o en `infrastructure/http/response.ts`; úsalo en el gateway.

### `domain/authGateway.ts`
```ts
export interface AuthGateway {
  checkHealth(): Promise<HealthStatus>;              // consulta GET /health → 'online' | 'offline'
  login(input: LoginInput): Promise<AuthSession>;
  registerCustomer(input: RegisterCustomerInput): Promise<AuthSession>;
  getCurrentUser(): Promise<AuthUser>;
  logout(): Promise<void>;
  createManagedUser(input: CreateManagedUserInput): Promise<AuthUser>;
}
```
Cero imports de React/DOM.

### `application/authUseCases.ts`
Clases con `execute(...)` e inyección por constructor de `AuthGateway`:
`CheckHealthUseCase`, `LoginUseCase` (valida con `validateLoginInput` antes de llamar y lanza `Error` con el primer mensaje), `RegisterCustomerUseCase`, `GetCurrentUserUseCase`, `LogoutUseCase`, `CreateManagedUserUseCase`.
Exporta `AuthUseCases` exactamente como en el contrato (Pick<..., 'execute'>).

### `infrastructure/http/authTokenStorage.ts`
- Clave `'gpis_ultima_milla_jwt'` en `localStorage`, con `try/catch` (modo privado / storage no disponible no debe romper la app).
- `getToken(): string | null`, `setToken(token: string): void`, `clearToken(): void`, `AUTH_TOKEN_STORAGE_KEY`.

### `infrastructure/http/httpAuthGateway.ts`
- `HttpAuthGateway implements AuthGateway`, constructor `(httpClient: HttpClient)`.
- Endpoints:
  - `GET /health` → `{ status: 'ok' }` (valida forma; si falla o hay error de red → devuelve `'offline'`, **no lances**: el badge de salud nunca debe romper la app).
  - `POST /auth/login` → `200 { token, user }`.
  - `POST /auth/register` → `201 { token, user }`.
  - `GET /auth/me` → `200 { user }`.
  - `POST /auth/logout` → `200 { ok: true }` (ignora el cuerpo, `void`).
  - `POST /auth/users` → `201 { user }`.
- Validación runtime estricta del `AuthUser` (todos los campos del contrato, `role` y `publicRole` en sus uniones, strings no vacíos, booleanos reales, `displayName`/`courierId` string o null). Si no cumple → `throw new Error('La respuesta del servidor no cumple el contrato de la API.')`.
- Persistencia del token: `login`/`registerCustomer` deben guardar el token con `setToken(...)`; `logout` debe llamar al endpoint y **siempre** `clearToken()` en `finally`; `getCurrentUser` no toca el token.
- NO añadas cabecera `Authorization` manualmente (el `HttpClient` la inyecta).

### `presentation/hooks/useAuth.ts`
```ts
export function useAuth(gateway: AuthGateway): UseAuthResult
```
Comportamiento:
1. Al montar: lanza `checkHealth` (badge) y, si `getToken()` existe, hidrata con `getCurrentUser()`:
   - si lanza `HttpError` 401/403 o cualquier error → `clearToken()` y `status='unauthenticated'`;
   - si responde → `status='authenticated'`, `user`.
   - sin token → `status='unauthenticated'` inmediatamente (sin parpadeo de carga).
   - `status` inicial `'loading'` solo si hay token guardado.
2. `login(input)`: valida; si inválido setea `error` y devuelve `false`. Llama `login.execute`; en éxito `setToken`, `user`, `status='authenticated'`, limpia `error`, devuelve `true`. En error setea `error` (usa `HttpError.message` si aplica) y devuelve `false`. `isSubmitting` gestionado.
3. `registerCustomer(input)`: análogo (el backend devuelve sesión y autentica al usuario recién creado; guarda token y pasa a `authenticated`).
4. `createManagedUser(input)`: valida; devuelve `AuthUser | null`; deja `error` seteado si falla.
5. `logout()`: llama `logout.execute()` (que ya limpia token), limpia `user` y `status='unauthenticated'` en `finally`.
6. `refreshMe()`: re-consulta `/auth/me` y actualiza `user`; si falla, setea `error` (sin desloguear salvo 401).
7. `retryHealth()`, `clearError()`, `forceSignOut()` (limpia token + estado, sin llamar a la red — lo invocará el handler global de 401).
8. No llames a `setState` después de desmontar (usa un flag `mounted` con `useRef` como en `features/orders/presentation/hooks/useAsyncList.ts`).
9. Evita `===` sobre objetos recreados en dependencias: memoiza los use cases con `useMemo` (como `features/zones/presentation/hooks/useZones.ts`).

### `presentation/components/AuthView.tsx`
`AuthView: FC<{ useCases: AuthUseCases }>` — pantalla de acceso:
- Título "Última Milla" + subtítulo español ("Acceso al sistema de gestión logística").
- Pestañas accesibles (`role="tab"`/`aria-selected`, o dos `Button` con `aria-pressed`) **"Iniciar sesión"** y **"Registrarse como cliente"**.
- Formulario login: `TextInput` email (`type="email"`, `autoComplete="username"`), `TextInput` password (`type="password"`, `autoComplete="current-password"`), botón "Entrar".
- Formulario registro: email, contraseña, nombre para mostrar (opcional), botón "Crear cuenta".
- Badge en vivo de `GET /health`: "Servidor en línea" (verde) / "Servidor sin conexión" (rojo) / "Verificando servidor..." + botón "Reintentar" que llama `retryHealth`.
- Bloque **"Cuentas de prueba rápida (Entorno Local)"** con 4 botones que rellenan el formulario de login:
  - `Admin / Personal` → `admin@logistica.local` / `Admin1234!`
  - `Repartidor Demo 1` → `repartidor1@logistica.local` / `Repartidor1234!`
  - `Repartidor Demo 2` → `repartidor2@logistica.local` / `Repartidor1234!`
  - `Cliente Demo` → `cliente@logistica.local` / `Cliente1234!`
- Errores con `<Alert type="error" title="Atención" onClose={clearError}>`; `isSubmitting` en los botones.
- Panel lateral/de resumen que enumere los endpoints de Auth usados (texto informativo), si aporta valor visual.

### `presentation/components/SessionBar.tsx`
`SessionBar: FC<SessionBarProps>` — barra superior de sesión:
- Muestra `displayName || email`, insignia del rol con etiqueta española: `personal` → "Administrador", `repartidor` → "Repartidor", `cliente` → "Cliente".
- Si `role === 'repartidor'` muestra `courierId` en monoespaciado (`courierId` puede ser `null`: muestra "Sin repartidor vinculado").
- Indicador de salud (`healthStatus`).
- Botón **"Verificar perfil (/auth/me)"** (`onVerifyProfile`) y botón **"Cerrar sesión"** (`variant="danger"` o `"outline"`, `onLogout`), ambos `type="button"`.
- `verificationMessage` opcional se muestra como `<Alert type="success" title="Perfil verificado">` o similar.

### `presentation/components/AdminUserManagementView.tsx`
`AdminUserManagementView: FC<{ useCases: AuthUseCases }>`:
- Formulario: email, contraseña, `Select` de rol (`admin`, `repartidor`, `cliente`), nombre para mostrar opcional → `createManagedUser`.
- Tabla/lista del historial de usuarios creados en la sesión actual con su UUID, email y rol.
- Muestra el resultado de `GET /health` con botón "Verificar sistema".
- Errores con `<Alert type="error">`, éxito con `<Alert type="success">`.

### `presentation/styles/auth.css`
Clases propias prefijadas `auth-` y `session-` usando `var(--token, fallback)` de `tokens.css`. Layout responsive con CSS grid. **No** redefinas estilos globales (`body`, `h1`, `:root`).

## Criterios de aceptación

- [ ] `domain/` y `application/` sin imports de React/DOM/`httpClient`/`infrastructure`.
- [ ] Todos los tipos importados con `import type`; imports relativos con extensión `.js`; sin `any`.
- [ ] `npm.cmd run typecheck` sin errores en `src/features/auth/**`.
- [ ] El gateway NO envía `Authorization` manual y sí envía `Content-Type: application/json` (lo hace `httpClient`).
- [ ] Textos de UI en español correcto (tildes/ñ).
- [ ] Barrels `index.ts` en `features/auth/` y en cada subcarpeta.

Al terminar, responde con: archivos creados, firmas exportadas relevantes, resultado de `typecheck` filtrado a tu carpeta, y cualquier desviación del contrato.
