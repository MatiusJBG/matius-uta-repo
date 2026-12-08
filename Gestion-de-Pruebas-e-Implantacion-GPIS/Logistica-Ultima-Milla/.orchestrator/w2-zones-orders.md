# Ola 2 · Subagente W2 — `Zones & Orders Complete Parity Implementer`

Lee PRIMERO y en su totalidad: `C:\Users\Matius\Desktop\Universidad\GESTION\proyectofinal\GPIS-proyecto-final-ultima-milla\.orchestrator\00-COMMON.md`

## Alcance de archivos (EXCLUSIVO)

Puedes crear/modificar **únicamente** archivos bajo:

- `...\GPIS-proyecto-final-ultima-milla-frontend\src\features\zones\`
- `...\GPIS-proyecto-final-ultima-milla-frontend\src\features\orders\`

Nada de `src/shared/**`, `src/bootstrap/**`, otras features, ni configuración. Otros 3 subagentes trabajan en paralelo.

## Estado actual (ya existe y funciona, NO lo rompas)

`src/features/zones/**` y `src/features/orders/**` ya están implementados con Clean Architecture y `typecheck` en verde. Debes **ampliarlos**, no reescribirlos desde cero. Lee todos sus archivos antes de tocar nada (son pocos y pequeños) y respeta su estilo.

Hoy `app.tsx` compone `OrderUseCases` con `composeOrderUseCases(...)` y renderiza `<OrderManagementView useCases={orderUseCases} />` y `<ZoneManagementView />`; el coordinador reescribirá el bootstrap, así que las firmas de la Sección 6.2 del COMMON son el contrato.

## Cambios exactos a realizar

### A. `features/zones`

1. **`domain/zoneRepository.ts`**: añade
   ```ts
   getById(id: string): Promise<Zone | null>;
   ```
2. **`domain/zone.ts`** (si no existe ya): añade validación de UUID reutilizable `isZoneId(value: string): boolean` (UUID v1-5 laxo como el backend: `/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i`) o una función equivalente documentada. Exporta desde `domain/index.ts`.
3. **`application/getZoneByIdUseCase.ts` (NUEVO)**: `export class GetZoneByIdUseCase { constructor(private readonly zoneRepository: ZoneRepository) {} public execute(id: string): Promise<Zone | null> }`.
   - Debe validar el formato UUID antes de llamar; si el id no es UUID, retorna `null` (no lances) — la UI mostrará "no encontrada".
   - Exporta desde `application/index.ts` y por tanto desde `features/zones/index.ts`.
4. **`infrastructure/http/httpZoneRepository.ts`**:
   - En `getAll()`: soportar el formato real del backend `{ items: Zone[] }` **además** de arreglo directo, `{ data }` y `{ zones }`. Valida que cada item sea una `Zone` (id UUID, `name` string, `createdAt`/`updatedAt` ISO) con guardas runtime; si no cumple el contrato, lanza `Error('La respuesta del servidor no cumple el contrato de la API.')`.
   - Implementa `getById(id: string): Promise<Zone | null>` → `GET /zones/${encodeURIComponent(id)}`; devuelve `null` si `HttpError.status === 404`; valida la forma de la respuesta (`ZoneDto` plano, sin envoltorio).
   - Mantén `create()`.
   - Mantén `defaultZoneRepository`.
5. **`presentation/hooks/useZones.ts`**: amplía el hook (mantén `useZones(repository: ZoneRepository = defaultZoneRepository)`):
   - Nuevos estados: `selectedZone: Zone | null`, `isLoadingDetail: boolean`, `detailError: string | null`.
   - Nuevas acciones: `inspectZone(id: string): Promise<void>` (ejecuta `GetZoneByIdUseCase`; si `null` → `detailError = 'No se encontró la zona solicitada.'`), `clearSelectedZone(): void`.
   - Mantén todo lo existente (`zones`, `isLoading`, `isCreating`, `error`, `successMessage`, `loadZones`, `createZone`, `clearFeedback`).
6. **`presentation/components/ZoneList.tsx`**: añade prop opcional `onSelectZone?: ((id: string) => void) | undefined` y una columna/botón **"Ver detalle"** (o "Ver detalle" como `<Button size="sm" variant="secondary">`) por fila que invoque `onSelectZone(zone.id)` con `aria-label` que incluya el nombre de la zona. Mantén las props obligatorias existentes (`zones`, `isLoading`).
7. **`presentation/components/ZoneManagementView.tsx`**:
   ```ts
   export interface ZoneManagementViewProps {
     httpClient?: HttpClient | undefined;   // import type { HttpClient } from '../../../shared/infrastructure/http/index.js'
     canCreateZone?: boolean | undefined;   // default true
   }
   export const ZoneManagementView: FC<ZoneManagementViewProps>
   ```
   - Construye el repositorio con `useMemo`: si `httpClient` está definido → `new HttpZoneRepository(httpClient)`; si no → `defaultZoneRepository`.
   - Pasa `repository` a `useZones(repository)`.
   - Panel de **Detalle de Zona (`GET /zones/:id`)**: cuando `selectedZone` esté activo muestra tarjeta con Nombre, ID (monoespaciado), `createdAt`, `updatedAt` (formateados y con sufijo UTC), y botón "Cerrar detalle" (`clearSelectedZone`). Mientras `isLoadingDetail` muestra `Spinner`; si `detailError`, `<Alert type="error">`.
   - Si `canCreateZone === false`: **no renderices `<ZoneForm />`** y muestra un `<Alert type="info" title="Modo consulta">` indicando que el rol actual solo puede consultar la cobertura. La rejilla debe adaptarse a una sola columna.
   - Pasa `onSelectZone={inspectZone}` a `<ZoneList />`.

### B. `features/orders`

1. **`presentation/components/OrderManagementView.tsx`**:
   ```ts
   export interface OrderManagementViewProps {
     useCases: OrderUseCases;
     canCreateOrder?: boolean | undefined; // default true
   }
   ```
   - Si `canCreateOrder === false` (rol `repartidor`): **no renderices** la tarjeta con `<OrderForm />`; muestra el listado y el detalle a ancho completo con un `<Alert type="info" title="Modo consulta">` ("Tu rol permite consultar pedidos, pero no crear nuevos pedidos."). Evita así que el repartidor reciba `403 FORBIDDEN`.
   - Mantén intacto el resto del comportamiento (filtros por `deliveryDate` y `zoneId`, detalle vía `?orderId=`, navegación con `pushState`, refresco).
2. **`presentation/components/OrderList.tsx`**: sin cambios obligatorios (mantén `onSelect?`).
3. Si detectas que `useOrders`/`useAsyncList` necesitan ajustes menores para el modo consulta, hazlos sin romper el contrato de `OrderUseCases` (`getZones`, `getOrders`, `getOrderById`, `registerOrder`) ni la firma `useOrders(useCases, initialFilters?)`.

### C. Accesibilidad y estilo

- Los componentes compartidos (`TextInput`, `Select`, `Button`, `Alert`, `Card`, `Spinner`, `EmptyState`) ya aportan `label`, `aria-invalid`, `aria-describedby`, `role`. Úsalos en lugar de HTML crudo cuando exista el componente.
- Añade al `zones.css`/`orders.css` las clases nuevas que necesites, con prefijo `zones-`/`orders-` y variables de `tokens.css`. No redefinas `body`, `:root`, `h1` ni clases globales.
- Textos en español con tildes correctas.

## Criterios de aceptación

- [ ] `GET /zones` funciona con `{ items: ZoneDto[] }` (y sigue tolerando formatos antiguos).
- [ ] `GET /zones/:id` se invoca desde "Ver detalle" y se muestra el panel de detalle.
- [ ] `canCreateZone === false` oculta el formulario de zona; `canCreateOrder === false` oculta el formulario de pedido.
- [ ] No se rompe ninguna firma existente de `OrderManagementView` (sigue aceptando `{ useCases }`) ni de `ZoneManagementView` (sigue pudiendo usarse sin props).
- [ ] `npm.cmd run typecheck` sin errores en `src/features/zones/**` y `src/features/orders/**`.
- [ ] Sin `any`, imports de tipos con `import type`, rutas relativas con `.js`.

Al terminar, responde con: archivos tocados/creados, firmas exportadas finales, resultado de `typecheck` filtrado a tus carpetas y desviaciones.
