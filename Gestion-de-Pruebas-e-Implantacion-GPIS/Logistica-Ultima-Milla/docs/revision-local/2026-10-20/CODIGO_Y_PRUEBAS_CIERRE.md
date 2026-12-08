# Código corregido y pruebas completas de la revisión final

Fuentes reales, sin marcadores TODO. El checkout sigue siendo la fuente de verdad. Los contratos de tipos y componentes importados se conservan en sus repositorios; estos bloques documentan los archivos corregidos y las suites completas relevantes.

## GPIS-proyecto-final-ultima-milla-frontend/src/shared/infrastructure/http/httpClient.ts

```typescript
export class HttpError extends Error {
  constructor(
    public readonly status: number,
    public readonly statusText: string,
    public readonly details?: unknown,
  ) {
    const detailMessage =
      typeof details === 'object' && details !== null && 'message' in details
        ? String((details as { message: unknown }).message)
        : undefined;

    super(detailMessage || `Error HTTP ${status}: ${statusText}`);
    this.name = 'HttpError';
  }
}

export type RequestOptions = Omit<RequestInit, 'headers'> & {
  headers?: Record<string, string> | undefined;
};

export interface HttpClient {
  get<T>(endpoint: string, options?: RequestOptions): Promise<T>;
  post<T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T>;
  put<T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T>;
  delete<T>(endpoint: string, options?: RequestOptions): Promise<T>;
}

function isTimeout(error: unknown): boolean {
  return error instanceof Error && error.name === 'TimeoutError';
}

export class FetchHttpClient implements HttpClient {
  private readonly baseUrl: string;

  constructor(baseUrl?: string, private readonly timeoutMs = 15_000) {
    if (!Number.isInteger(timeoutMs) || timeoutMs < 1 || timeoutMs > 2_147_483_647) {
      throw new Error('El timeout HTTP debe ser un entero positivo en milisegundos.');
    }
    const rawBaseUrl = baseUrl ?? import.meta.env.VITE_API_BASE_URL ?? 'http://127.0.0.1:3000';
    this.baseUrl = rawBaseUrl.endsWith('/') ? rawBaseUrl.slice(0, -1) : rawBaseUrl;
  }

  private buildUrl(endpoint: string): string {
    const cleanEndpoint = endpoint.startsWith('/') ? endpoint : `/${endpoint}`;
    return `${this.baseUrl}${cleanEndpoint}`;
  }

  private async readResponse<T>(response: Response): Promise<T> {
    if (!response.ok) {
      const text = await response.text();
      let details: unknown = text;
      try { details = JSON.parse(text); } catch { /* Preserve text/HTML proxy errors. */ }
      throw new HttpError(response.status, response.statusText, details);
    }
    if (response.status === 204) return undefined as T;
    return response.headers.get('content-type')?.includes('application/json')
      ? await response.json() as T
      : await response.text() as T;
  }

  private async request<T>(endpoint: string, init: RequestOptions = {}): Promise<T> {
    const url = this.buildUrl(endpoint);

    const headers: Record<string, string> = {
      Accept: 'application/json',
      ...init.headers,
    };

    let body = init.body;
    if (init.body && typeof init.body === 'object' && !(init.body instanceof FormData)) {
      headers['Content-Type'] = 'application/json';
      body = JSON.stringify(init.body);
    }

    const { headers: _ignoredHeaders, body: _ignoredBody, ...restInit } = init;
    const fetchConfig: RequestInit = {
      ...restInit,
      headers,
      signal: init.signal
        ? AbortSignal.any([init.signal, AbortSignal.timeout(this.timeoutMs)])
        : AbortSignal.timeout(this.timeoutMs),
    };

    if (body !== undefined) {
      fetchConfig.body = body;
    }

    try {
      const response = await fetch(url, fetchConfig);

      return await this.readResponse<T>(response);
    } catch (networkError) {
      if (networkError instanceof HttpError) throw networkError;
      if (isTimeout(networkError) ||
          (fetchConfig.signal?.aborted && isTimeout(fetchConfig.signal.reason))) {
        const uncertainWrite = init.method !== 'GET';
        const message = uncertainWrite
          ? 'No se recibió confirmación del servidor. Consulta el listado antes de volver a registrar la operación.'
          : 'El servidor superó el tiempo de espera. Intenta consultar nuevamente.';
        throw new HttpError(0, 'TimeoutError', { message });
      }
      const message = networkError instanceof Error ? networkError.message : 'Error de red';
      throw new HttpError(0, 'NetworkError', { message: `No se pudo conectar con el servidor: ${message}` });
    }
  }

  public get<T>(endpoint: string, options?: RequestOptions): Promise<T> {
    return this.request<T>(endpoint, { ...options, method: 'GET' });
  }

  public post<T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T> {
    const init: RequestOptions = {
      ...options,
      method: 'POST',
    };
    if (body !== undefined) {
      init.body = body as BodyInit;
    }
    return this.request<T>(endpoint, init);
  }

  public put<T>(endpoint: string, body?: unknown, options?: RequestOptions): Promise<T> {
    const init: RequestOptions = {
      ...options,
      method: 'PUT',
    };
    if (body !== undefined) {
      init.body = body as BodyInit;
    }
    return this.request<T>(endpoint, init);
  }

  public delete<T>(endpoint: string, options?: RequestOptions): Promise<T> {
    return this.request<T>(endpoint, { ...options, method: 'DELETE' });
  }
}

export const defaultHttpClient = new FetchHttpClient();
```

## GPIS-proyecto-final-ultima-milla-frontend/src/shared/ui/hooks/useAsyncList.ts

```typescript
import { useCallback, useEffect, useRef, useState } from 'react';

export function useAsyncList<T>(load: () => Promise<T[]>) {
  const [items, setItems] = useState<T[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const version = useRef(0);
  const mounted = useRef(false);

  const refresh = useCallback(async () => {
    const request = ++version.current;
    setIsLoading(true);
    setError(null);
    try {
      const data = await load();
      if (mounted.current && request === version.current) setItems(data);
    } catch (error_) {
      if (mounted.current && request === version.current) {
        setError(error_ instanceof Error ? error_.message : 'No se pudo recuperar el listado.');
      }
    } finally {
      if (mounted.current && request === version.current) setIsLoading(false);
    }
  }, [load]);

  const updateItems = useCallback((update: (previous: T[]) => T[]) => {
    // A query started before a successful write cannot replace the newer state.
    ++version.current;
    setIsLoading(false);
    setItems(update);
  }, []);
  const clearError = useCallback(() => setError(null), []);

  useEffect(() => {
    mounted.current = true;
    void refresh();
    return () => { mounted.current = false; ++version.current; };
  }, [refresh]);

  return { items, isLoading, error, refresh, updateItems, clearError };
}
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/zones/presentation/hooks/useZones.ts

```typescript
import { useCallback, useState } from 'react';
import type { ZoneUseCases } from '../../application/zoneUseCases.js';
import { useAsyncList } from '../../../../shared/ui/hooks/useAsyncList.js';

export function useZones({ getZones, registerZone }: ZoneUseCases) {
  const [isCreating, setIsCreating] = useState(false);
  const [writeError, setWriteError] = useState<string | null>(null);
  const [successMessage, setSuccessMessage] = useState<string | null>(null);
  const load = useCallback(() => getZones.execute(), [getZones]);
  const { items: zones, isLoading, error: loadError, refresh: loadZones, updateItems } = useAsyncList(load);

  const createZone = useCallback(async (name: string): Promise<boolean> => {
    setIsCreating(true);
    setWriteError(null);
    setSuccessMessage(null);
    try {
      const newZone = await registerZone.execute({ name });
      updateItems(previous => [newZone, ...previous.filter(zone => zone.id !== newZone.id)]);
      setSuccessMessage(`Zona "${newZone.name}" creada exitosamente.`);
      return true;
    } catch (error_) {
      setWriteError(error_ instanceof Error ? error_.message : 'Error al crear la zona');
      return false;
    } finally { setIsCreating(false); }
  }, [registerZone, updateItems]);

  const clearFeedback = useCallback(() => {
    setWriteError(null);
    setSuccessMessage(null);
  }, []);

  return { zones, isLoading, isCreating, error: writeError ?? loadError, loadError, successMessage, loadZones, createZone, clearFeedback };
}
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/orders/presentation/hooks/useOrders.ts

```typescript
import { useCallback, useState } from 'react';
import type { CreateOrderInput, OrderFilters } from '../../domain/index.js';
import type { OrderUseCases } from '../../application/orderUseCases.js';
import { useAsyncList } from '../../../../shared/ui/hooks/useAsyncList.js';

export function useOrders({ getZones, getOrders, registerOrder }: OrderUseCases) {
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [writeError, setWriteError] = useState<string | null>(null);
  const [successMessage, setSuccessMessage] = useState<string | null>(null);
  const [filters, setFilters] = useState<OrderFilters>({});
  const fetchZones = useCallback(() => getZones.execute(), [getZones]);
  const fetchOrders = useCallback(() => getOrders.execute(filters), [getOrders, filters]);
  const zoneList = useAsyncList(fetchZones);
  const orderList = useAsyncList(fetchOrders);
  const { items: zones } = zoneList;
  const { updateItems } = orderList;

  const createOrder = useCallback(async (input: CreateOrderInput): Promise<boolean> => {
    setIsSubmitting(true);
    setWriteError(null);
    setSuccessMessage(null);
    try {
      const created = await registerOrder.execute(input);
      const enriched = { ...created, zoneName: zones.find(zone => zone.id === created.zoneId)?.name };
      updateItems(previous => {
        if ((filters.zoneId && created.zoneId !== filters.zoneId) ||
            (filters.deliveryDate && created.deliveryDate !== filters.deliveryDate)) return previous;
        return [enriched, ...previous.filter(order => order.id !== created.id)];
      });
      setSuccessMessage(`Pedido para "${created.deliveryAddress}" creado exitosamente.`);
      return true;
    } catch (error_) {
      setWriteError(error_ instanceof Error ? error_.message : 'Error al registrar el pedido');
      return false;
    } finally { setIsSubmitting(false); }
  }, [registerOrder, zones, filters, updateItems]);

  const clearFeedback = useCallback(() => {
    setWriteError(null);
    setSuccessMessage(null);
  }, []);

  return {
    orders: orderList.items, zones, filters, setFilters,
    isLoadingZones: zoneList.isLoading, isLoadingOrders: orderList.isLoading, isSubmitting,
    error: writeError ?? zoneList.error ?? orderList.error, ordersError: orderList.error,
    successMessage, loadZones: zoneList.refresh, loadOrders: orderList.refresh, createOrder, clearFeedback,
  };
}
```

## GPIS-proyecto-final-ultima-milla-frontend/src/bootstrap/compose-use-cases.ts

```typescript
import { CreateZoneUseCase, GetZonesUseCase } from '../features/zones/application/index.js';
import { CreateOrderUseCase, GetOrdersUseCase } from '../features/orders/application/index.js';
import type { ZoneRepository } from '../features/zones/domain/index.js';
import type { OrderGateway } from '../features/orders/domain/index.js';
import type { ZoneUseCases } from '../features/zones/application/zoneUseCases.js';
import type { OrderUseCases } from '../features/orders/application/orderUseCases.js';

export function composeZoneUseCases(repository: ZoneRepository): ZoneUseCases {
  return { getZones: new GetZonesUseCase(repository), registerZone: new CreateZoneUseCase(repository) };
}
export function composeOrderUseCases(gateway: OrderGateway, repository: ZoneRepository): OrderUseCases {
  return { getZones: new GetZonesUseCase(repository), getOrders: new GetOrdersUseCase(gateway), registerOrder: new CreateOrderUseCase(gateway) };
}
```

## GPIS-proyecto-final-ultima-milla-frontend/scripts/run-system.mjs

```javascript
import { spawnSync, execFileSync } from 'node:child_process';
import { existsSync, readFileSync, unlinkSync } from 'node:fs';
import { resolve } from 'node:path';
import process from 'node:process';

const directory = process.env.BACKEND_DIR;
if (!directory) throw new Error('Configura BACKEND_DIR con el clon backend a verificar.');
const backend = resolve(directory);
if (!existsSync(resolve(backend, 'scripts/run-postgres-integration.mjs'))) throw new Error('BACKEND_DIR no contiene el harness canónico.');
const revision = execFileSync('git', ['rev-parse', 'HEAD'], { cwd: backend, encoding: 'utf8' }).trim();
const expected = process.env.BACKEND_COMMIT;
if (expected && (!/^[0-9a-f]{40}$/.test(expected) || expected !== revision)) throw new Error('La revisión backend no coincide con BACKEND_COMMIT.');
if (!process.env.DATABASE_PACKAGE_DIR) throw new Error('Configura DATABASE_PACKAGE_DIR con el paquete DB verificado.');
const manifest = JSON.parse(readFileSync(resolve(backend, '.ci/database-package.json'), 'utf8'));
const command = resolve('scripts/run-system-browser.mjs');
const report = resolve(process.env.E2E_REPORT_DIR ?? 'reports/e2e', 'acceptance.json');
for (const name of ['acceptance.json', 'cypress-results.json', 'data.json']) {
  const previous = resolve(process.env.E2E_REPORT_DIR ?? 'reports/e2e', name);
  if (existsSync(previous)) unlinkSync(previous);
}
const result = spawnSync(process.execPath, ['scripts/run-postgres-integration.mjs', '--', process.execPath, command], {
  cwd: backend, stdio: 'inherit', timeout: 660_000,
  env: { ...process.env, BACKEND_DIR: backend, FRONTEND_DIR: process.cwd(),
    DATABASE_PACKAGE_DIR: resolve(process.env.DATABASE_PACKAGE_DIR), POSTGRES_IMAGE: manifest.postgresImage },
});
if (result.error) throw result.error;
process.exitCode = result.status ?? 1;
if (result.status === 0 && (!existsSync(report) || JSON.parse(readFileSync(report, 'utf8')).result !== 'PASS')) {
  throw new Error('Cypress terminó sin una evidencia PASS; la ejecución no se acepta.');
}
```

## GPIS-proyecto-final-ultima-milla-frontend/scripts/run-system-browser.mjs

```javascript
import { execFileSync, spawn } from 'node:child_process';
import { readFileSync, mkdirSync, writeFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import process from 'node:process';
import { createServer } from 'vite';

const frontend = resolve(process.env.FRONTEND_DIR);
const backend = resolve(process.env.BACKEND_DIR);
const reports = resolve(frontend, process.env.E2E_REPORT_DIR ?? 'reports/e2e');
mkdirSync(reports, { recursive: true });
const revision = directory => execFileSync('git', ['rev-parse', 'HEAD'], { cwd: directory, encoding: 'utf8' }).trim();
const contract = JSON.parse(readFileSync(resolve(frontend, 'docs/contracts/version.json'), 'utf8'));
const canonical = readFileSync(resolve(backend, contract.path), 'utf8').replaceAll('\r\n', '\n');
if (createHash('sha256').update(canonical).digest('hex') !== contract.sha256) throw new Error('Contrato backend incompatible con la revisión frontend.');
const port = Number(process.env.E2E_WEB_PORT ?? '5173');
if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error('E2E_WEB_PORT inválido.');
const origin = `http://127.0.0.1:${port}`;
const { createDatabaseClient } = await import(pathToFileURL(resolve(backend, 'dist/bootstrap/database.js')).href);
const { createPersistedApp } = await import(pathToFileURL(resolve(backend, 'dist/bootstrap/create-persisted-app.js')).href);
const database = createDatabaseClient(process.env.TEST_DATABASE_URL);
let api;
let web;
try {
  await database.$connect();
  const app = createPersistedApp(database, origin);
  api = await new Promise((done, reject) => { const server = app.listen(0, '127.0.0.1', () => done(server)); server.once('error', reject); });
  const apiUrl = `http://127.0.0.1:${api.address().port}`;
  process.env.VITE_API_BASE_URL = apiUrl;
  process.env.E2E_API_URL = apiUrl;
  process.env.E2E_REPORT_DIR = reports;
  delete process.env.ELECTRON_RUN_AS_NODE;
  web = await createServer({ root: frontend, server: { host: '127.0.0.1', port, strictPort: true, hmr: false } });
  await web.listen();
  // Keep the browser CLI isolated from the HTTP server process.
  const status = await new Promise((done, reject) => {
    const child = spawn(process.execPath, [resolve(frontend, 'node_modules/cypress/bin/cypress'), 'run',
      '--project', frontend, '--config-file', resolve(frontend, 'cypress.config.mjs'), '--browser', 'electron',
      '--config', JSON.stringify({ baseUrl: origin }), '--expose', JSON.stringify({ apiUrl }),
      '--reporter', 'junit', '--reporter-options', JSON.stringify({ mochaFile: resolve(reports, 'cp-015-[hash].xml'), toConsole: true })],
    { cwd: frontend, stdio: ['ignore', 'inherit', 'inherit'], env: process.env });
    child.once('error', reject);
    child.once('exit', code => done(code ?? 1));
  });
  const results = JSON.parse(readFileSync(resolve(reports, 'cypress-results.json'), 'utf8'));
  const passed = status === 0 && !('failures' in results) && results.totalFailed === 0 && results.totalPassed >= 2;
  const evidence = { recordedAt: new Date().toISOString(), backendCommit: revision(backend), frontendCommit: revision(frontend),
    contract, postgresImage: process.env.POSTGRES_IMAGE, databaseProject: process.env.TEST_DATABASE_PROJECT,
    result: passed ? 'PASS' : 'FAIL', totalPassed: results.totalPassed ?? 0, totalFailed: results.totalFailed ?? results.failures ?? 1,
    runs: results.runs?.map(run => ({ spec: run.spec.relative, tests: run.tests.map(test => ({ title: test.title, state: test.state })) })) ?? [] };
  writeFileSync(resolve(reports, 'acceptance.json'), JSON.stringify(evidence, null, 2) + '\n');
  if (!passed) throw new Error('CP-015 no aprobado; revisar el reporte Cypress.');
} finally {
  await web?.close();
  if (api) { api.closeAllConnections(); await new Promise(done => api.close(done)); }
  await database.$disconnect();
}
```

## GPIS-proyecto-final-ultima-milla-frontend/scripts/normalize-coverage.mjs

```javascript
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { isAbsolute, resolve, relative } from 'node:path';
import process from 'node:process';

// Normalize only LCOV source paths for scanners running in Linux containers.
// Counts and branch/function records remain exactly as measured by c8.
const file = resolve('coverage/lcov.info');
const report = readFileSync(file, 'utf8').replace(/^SF:(.+)$/gm, (_line, source) => {
  const normalized = source.trim().replaceAll('\\', '/');
  const local = relative(process.cwd(), resolve(normalized));
  if (isAbsolute(normalized) || local.startsWith('..') || !existsSync(normalized)) {
    throw new Error(`LCOV source outside the application: ${normalized}`);
  }
  return `SF:${normalized}`;
});
writeFileSync(file, report);
```

## GPIS-proyecto-final-ultima-milla-frontend/cypress.config.mjs

```javascript
import { mkdirSync, writeFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { defineConfig } from 'cypress';
import process from 'node:process';

export default defineConfig({
  expose: { apiUrl: process.env.E2E_API_URL ?? 'http://127.0.0.1:3000' },
  e2e: {
    baseUrl: 'http://127.0.0.1:5173',
    specPattern: 'cypress/e2e/**/*.cy.js',
    supportFile: false,
    setupNodeEvents(on) {
      on('after:run', results => {
        const directory = resolve(process.env.E2E_REPORT_DIR ?? 'reports/e2e');
        mkdirSync(directory, { recursive: true });
        writeFileSync(resolve(directory, 'cypress-results.json'), JSON.stringify(results, null, 2) + '\n');
      });
      on('task', {
        recordAcceptance(data) {
          const directory = resolve(process.env.E2E_REPORT_DIR ?? 'reports/e2e');
          mkdirSync(directory, { recursive: true });
          writeFileSync(resolve(directory, 'data.json'), JSON.stringify(data, null, 2) + '\n');
          return null;
        },
      });
    },
    video: false,
  },
});
```

## GPIS-proyecto-final-ultima-milla-frontend/cypress/e2e/zones-orders.cy.js

```javascript
describe('CP-015: zonas y pedidos contra API y PostgreSQL reales', () => {
  it('registra, recarga y filtra un pedido persistido', () => {
    const zoneName = `E2E-${Date.now()}`;
    const address = `Entrega ${zoneName}`;
    // A future local day avoids time-zone boundaries and the SQL past-date rule.
    const tomorrow = new Date(Date.now() + 2 * 86_400_000);
    const calendar = new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Guayaquil', year: 'numeric', month: '2-digit', day: '2-digit' });
    const deliveryDate = calendar.format(tomorrow);
    const otherDate = calendar.format(new Date(tomorrow.getTime() + 86_400_000));
    const apiUrl = Cypress.expose('apiUrl');
    cy.request(`${apiUrl}/health`).its('body.status').should('eq', 'ok');
    cy.intercept('POST', `${apiUrl}/zones`).as('createZone');
    cy.intercept('POST', `${apiUrl}/orders`).as('createOrder');
    cy.visit('/');
    cy.get('#zone-name-input').type(zoneName);
    cy.contains('button', 'Crear Zona').click();
    cy.wait('@createZone').its('response.statusCode').should('eq', 201);
    cy.reload();
    cy.contains(zoneName).should('be.visible');
    cy.contains('button', 'Pedidos (HU-PED-01)').click();
    cy.get('#order-zone-select').select(zoneName);
    cy.get('#order-address-input').type(address);
    cy.get('#order-date-input').type(deliveryDate);
    cy.get('#order-time-input').type('14:30');
    cy.contains('button', 'Crear Pedido').click();
    cy.wait('@createOrder').then(({ response }) => {
      expect(response.statusCode).to.eq(201);
      expect(response.body.status).to.eq('pendiente');
      cy.task('recordAcceptance', { case: 'CP-015', zoneName, address, deliveryDate, deliveryTime: '14:30', orderId: response.body.id, zoneId: response.body.zoneId, expectedStatus: 'pendiente', actualStatus: response.body.status });
      cy.request(`${apiUrl}/orders/${response.body.id}`).its('body.deliveryAddress').should('eq', address);
    });
    cy.reload();
    cy.contains('button', 'Pedidos (HU-PED-01)').click();
    cy.get('table').contains(address).should('be.visible');
    cy.get('#filter-zone').select(zoneName);
    cy.get('#filter-date').type(deliveryDate);
    cy.contains('button', /^Filtrar$/).click();
    cy.get('table').contains(address).should('be.visible');
    cy.get('#filter-date').clear().type(otherDate);
    cy.contains('button', /^Filtrar$/).click();
    cy.contains('No hay pedidos registrados').should('be.visible');
    cy.contains('button', 'Limpiar filtros').click();
    cy.get('table').contains(address).should('be.visible');
  });

  it('muestra el error de validación de una zona vacía', () => {
    cy.visit('/');
    cy.contains('button', 'Crear Zona').click();
    cy.contains('El nombre de la zona no puede estar vacío').should('be.visible');
  });
});
```

## GPIS-proyecto-final-ultima-milla-frontend/test/hooks.test.mjs

```javascript
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { JSDOM } from 'jsdom';
import { createServer } from 'vite';
import { act, createElement, useMemo } from 'react';

let vite;
let dom;
let createRoot;
let useZones;
let useOrders;
let OrderManagementView;
let ZoneManagementView;
let App;
let Alert;
const zone = { id: 'a0000000-0000-4000-8000-000000000001', name: 'Centro', createdAt: '2026-10-20T10:00:00.000Z', updatedAt: '2026-10-20T10:00:00.000Z' };
function deferred() {
  let resolve;
  const promise = new Promise(done => { resolve = done; });
  return { promise, resolve };
}
async function mount(hook, render = () => null) {
  const container = document.createElement('div');
  document.body.append(container);
  const root = createRoot(container);
  let state;
  function Harness() { state = hook(); return render(state); }
  await act(async () => { root.render(createElement(Harness)); });
  return { container, get state() { return state; }, async close() { await act(async () => root.unmount()); container.remove(); } };
}
before(async () => {
  dom = new JSDOM('<!doctype html><html><body></body></html>');
  globalThis.window = dom.window;
  globalThis.document = dom.window.document;
  globalThis.IS_REACT_ACT_ENVIRONMENT = true;
  ({ createRoot } = await import('react-dom/client'));
  vite = await createServer({ server: { middlewareMode: true, hmr: false }, appType: 'custom' });
  let zoneModule, orderModule, zoneView, orderView;
  ({ useZones: zoneModule } = await vite.ssrLoadModule('/src/features/zones/presentation/hooks/useZones.ts'));
  ({ useOrders: orderModule } = await vite.ssrLoadModule('/src/features/orders/presentation/hooks/useOrders.ts'));
  ({ OrderManagementView: orderView } = await vite.ssrLoadModule('/src/features/orders/presentation/components/OrderManagementView.tsx'));
  ({ ZoneManagementView: zoneView } = await vite.ssrLoadModule('/src/features/zones/presentation/components/ZoneManagementView.tsx'));
  ({ App } = await vite.ssrLoadModule('/src/bootstrap/app.tsx'));
  ({ Alert } = await vite.ssrLoadModule('/src/shared/ui/Alert/Alert.tsx'));
  const { composeZoneUseCases, composeOrderUseCases } = await vite.ssrLoadModule('/src/bootstrap/compose-use-cases.ts');
  useZones = repository => zoneModule(useMemo(() => composeZoneUseCases(repository), [repository]));
  useOrders = (gateway, repository) => orderModule(useMemo(() => composeOrderUseCases(gateway, repository), [gateway, repository]));
  ZoneManagementView = ({ repository }) => createElement(zoneView, { useCases: useMemo(() => composeZoneUseCases(repository), [repository]) });
  OrderManagementView = ({ orderGateway, zoneRepository }) => createElement(orderView, { useCases: useMemo(() => composeOrderUseCases(orderGateway, zoneRepository), [orderGateway, zoneRepository]) });

});

test('closing query feedback never turns a failed zones query into an empty success', async () => {
  let fail = true;
  const repository = { getAll: async () => { if (fail) throw new Error('API no disponible'); return []; } };
  const view = await mount(() => null, () => createElement(ZoneManagementView, { repository }));
  try {
    assert.match(view.container.textContent, /API no disponible/);
    const close = view.container.querySelector('.ui-alert__close');
    if (close) await act(async () => { close.dispatchEvent(new dom.window.MouseEvent('click', { bubbles: true })); });
    assert.doesNotMatch(view.container.textContent, /No hay zonas registradas/);
    assert.match(view.container.textContent, /API no disponible/);
    fail = false;
    await act(async () => {
      view.container.querySelector('[aria-label="Refrescar lista de zonas"]').dispatchEvent(new dom.window.MouseEvent('click', { bubbles: true }));
    });
    assert.match(view.container.textContent, /No hay zonas registradas/);
  } finally { await view.close(); }
});

test('query failures render feedback without claiming that no orders exist', async () => {
  const orderGateway = { getAll: async () => { throw new Error('API fuera de servicio'); } };
  const zoneRepository = { getAll: async () => [zone] };
  const view = await mount(() => null, () => createElement(OrderManagementView, { orderGateway, zoneRepository }));
  try {
    assert.match(view.container.textContent, /API fuera de servicio/);
    assert.doesNotMatch(view.container.textContent, /No hay pedidos registrados/);
  } finally { await view.close(); }
});

test('filters reach the order query and clearing them reloads the unfiltered list', async () => {
  const calls = [];
  const orderGateway = { getAll: async filters => { calls.push(filters); return []; } };
  const zoneRepository = { getAll: async () => [zone] };
  const view = await mount(() => useOrders(orderGateway, zoneRepository));
  try {
    const filters = { deliveryDate: '2099-10-20', zoneId: zone.id };
    await act(async () => { view.state.setFilters(filters); });
    assert.deepEqual(calls.at(-1), filters);
    await act(async () => { view.state.setFilters({}); });
    assert.deepEqual(calls.at(-1), {});
  } finally { await view.close(); }
});
after(async () => { await vite?.close(); dom?.window.close(); });

test('orders query errors reach presentation and a successful retry clears them', async () => {
  let fail = true;
  const orderGateway = { getAll: async () => { if (fail) throw new Error('API fuera de servicio'); return []; } };
  const zoneRepository = { getAll: async () => [zone] };
  const view = await mount(() => useOrders(orderGateway, zoneRepository));
  try {
    assert.match(view.state.error ?? '', /API fuera de servicio/);
    fail = false;
    await act(async () => { await view.state.loadOrders(); });
    assert.equal(view.state.error, null);
  } finally { await view.close(); }
});
test('a stale zones request cannot overwrite a newer refresh', async () => {
  const first = deferred();
  let calls = 0;
  const repository = { getAll: () => ++calls === 1 ? first.promise : Promise.resolve([zone]) };
  const view = await mount(() => useZones(repository));
  try {
    await act(async () => { await view.state.loadZones(); });
    await act(async () => { first.resolve([]); await first.promise; });
    assert.deepEqual(view.state.zones, [zone]);
    assert.equal(view.state.isLoading, false);
  } finally { await view.close(); }
});
test('an in flight zones query cannot erase a successful registration', async () => {
  const first = deferred();
  const repository = { getAll: () => first.promise, create: async () => zone };
  const view = await mount(() => useZones(repository));
  try {
    await act(async () => { assert.equal(await view.state.createZone('Centro'), true); });
    await act(async () => { first.resolve([]); await first.promise; });
    assert.deepEqual(view.state.zones, [zone]);
  } finally { await view.close(); }
});

const orderInput = { zoneId: zone.id, deliveryAddress: 'Entrega Centro', deliveryDate: '2099-10-20', deliveryTime: '14:30' };
const persistedOrder = { ...orderInput, id: 'b0000000-0000-4000-8000-000000000001', status: 'pendiente', createdAt: zone.createdAt, updatedAt: zone.updatedAt };

test('successful order registration preserves active filters and does not duplicate the new item', async () => {
  const gateway = { getAll: async () => [], create: async () => persistedOrder };
  const repository = { getAll: async () => [zone] };
  const view = await mount(() => useOrders(gateway, repository));
  try {
    await act(async () => { view.state.setFilters({ zoneId: zone.id, deliveryDate: orderInput.deliveryDate }); });
    await act(async () => { assert.equal(await view.state.createOrder(orderInput), true); });
    assert.equal(view.state.orders[0].zoneName, zone.name);
    await act(async () => { assert.equal(await view.state.createOrder(orderInput), true); });
    assert.equal(view.state.orders.length, 1);
    await act(async () => { view.state.clearFeedback(); });
    assert.equal(view.state.successMessage, null);
    await act(async () => { view.state.setFilters({ deliveryDate: '2099-10-21' }); });
    await act(async () => { assert.equal(await view.state.createOrder(orderInput), true); });
    assert.equal(view.state.orders.length, 0);
  } finally { await view.close(); }
});

test('an unconfirmed order write keeps the existing list and never reports success', async () => {
  const gateway = { getAll: async () => [persistedOrder], create: async () => { throw new Error('Consulta el listado antes de volver a registrar'); } };
  const repository = { getAll: async () => [zone] };
  const view = await mount(() => useOrders(gateway, repository));
  try {
    await act(async () => { assert.equal(await view.state.createOrder(orderInput), false); });
    assert.equal(view.state.orders.length, 1);
    assert.equal(view.state.successMessage, null);
    assert.equal(view.state.isSubmitting, false);
    assert.match(view.state.error, /Consulta el listado/);
  } finally { await view.close(); }
});

test('bootstrap connects both navigation screens to the configured HTTP adapters', async () => {
  const originalFetch = globalThis.fetch;
  const calls = [];
  globalThis.fetch = async url => {
    calls.push(String(url));
    return new globalThis.Response(JSON.stringify({ items: String(url).endsWith('/zones') ? [zone] : [] }), { headers: { 'content-type': 'application/json' } });
  };
  let view;
  try {
    view = await mount(() => null, () => createElement(App));
    assert.match(view.container.querySelector('table').textContent, /Centro/);
    const orders = [...view.container.querySelectorAll('[role="tab"]')].find(button => button.textContent.includes('Pedidos'));
    await act(async () => { orders.dispatchEvent(new dom.window.MouseEvent('click', { bubbles: true })); });
    assert.equal(orders.getAttribute('aria-selected'), 'true');
    assert.match(view.container.textContent, /No hay pedidos registrados/);
    assert.ok(calls.some(url => url.endsWith('/zones')));
    assert.ok(calls.some(url => url.endsWith('/orders')));
  } finally { await view?.close(); globalThis.fetch = originalFetch; }
});

test('zones screen announces a pending query and then renders the persisted zone', async () => {
  const pending = deferred();
  const repository = { getAll: () => pending.promise };
  const view = await mount(() => null, () => createElement(ZoneManagementView, { repository }));
  try {
    assert.match(view.container.querySelector('output').textContent, /Cargando|Obteniendo/);
    assert.doesNotMatch(view.container.textContent, /No hay zonas registradas/);
    await act(async () => { pending.resolve([zone]); await pending.promise; });
    assert.match(view.container.querySelector('table').textContent, /Centro/);
  } finally { await view.close(); }
});

test('success feedback uses a live output and its close action is accessible', async () => {
  let closed = false;
  const view = await mount(() => null, () => createElement(Alert, { type: 'success', title: 'Registro confirmado', onClose: () => { closed = true; } }, 'Pedido guardado'));
  try {
    assert.match(view.container.querySelector('output[aria-live="polite"]').textContent, /Pedido guardado/);
    await act(async () => { view.container.querySelector('[aria-label="Cerrar notificación"]').dispatchEvent(new dom.window.MouseEvent('click', { bubbles: true })); });
    assert.equal(closed, true);
  } finally { await view.close(); }
});

test('an empty order form displays required-field errors without persisting an order', async () => {
  let writes = 0;
  const orderGateway = { getAll: async () => [], create: async () => { ++writes; return persistedOrder; } };
  const zoneRepository = { getAll: async () => [zone] };
  const view = await mount(() => null, () => createElement(OrderManagementView, { orderGateway, zoneRepository }));
  try {
    await act(async () => { view.container.querySelector('.orders-form').dispatchEvent(new dom.window.Event('submit', { bubbles: true, cancelable: true })); });
    assert.equal(writes, 0);
    assert.ok(view.container.querySelectorAll('[aria-invalid="true"]').length >= 3);
    assert.match(view.container.textContent, /dirección|Dirección/);
  } finally { await view.close(); }
});
```

## GPIS-proyecto-final-ultima-milla-frontend/test/http.integration.test.mjs

```javascript
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer as createHttpServer } from 'node:http';
import { URL } from 'node:url';
import { setTimeout as delay } from 'node:timers/promises';
import { createServer } from 'vite';

let vite;
let server;
let client;
let HttpError;
let FetchHttpClient;
let baseUrl;
let zones;
let orders;
let reply;
let received;
const zone = { id: 'a0000000-0000-4000-8000-000000000001', name: 'Centro', createdAt: '2026-10-20T10:00:00.000Z', updatedAt: '2026-10-20T10:00:00.000Z' };
const order = { id: 'b0000000-0000-4000-8000-000000000001', zoneId: zone.id, deliveryAddress: 'A', deliveryDate: '2099-10-20', deliveryTime: '14:30', status: 'pendiente', createdAt: zone.createdAt, updatedAt: zone.updatedAt };

before(async () => {
  vite = await createServer({ server: { middlewareMode: true, hmr: false }, appType: 'custom' });
  server = createHttpServer(async (request, response) => {
    let body = '';
    for await (const chunk of request) body += chunk;
    received = { url: request.url, method: request.method, contentType: request.headers['content-type'], body: body ? JSON.parse(body) : undefined };
    const current = reply;
    if (current.flushHeaders) {
      response.writeHead(current.status ?? 200, { 'Content-Type': 'application/json' });
      response.flushHeaders();
    }
    if (current.delay) await delay(current.delay);
    if (!current.flushHeaders) response.writeHead(current.status ?? 200, { 'Content-Type': current.type ?? 'application/json' });
    response.end(typeof current.body === 'string' ? current.body : JSON.stringify(current.body));
  });
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const http = await vite.ssrLoadModule('/src/shared/infrastructure/http/httpClient.ts');
  HttpError = http.HttpError;
  FetchHttpClient = http.FetchHttpClient;
  baseUrl = `http://127.0.0.1:${server.address().port}`;
  client = new FetchHttpClient(baseUrl);
  const { HttpZoneRepository } = await vite.ssrLoadModule('/src/features/zones/infrastructure/http/httpZoneRepository.ts');
  const { HttpOrderGateway } = await vite.ssrLoadModule('/src/features/orders/infrastructure/http/httpOrderGateway.ts');
  zones = new HttpZoneRepository(client);
  orders = new HttpOrderGateway(client);
});

after(async () => {
  if (server) await new Promise(resolve => server.close(resolve));
  await vite?.close();
});

test('GET /zones consumes the canonical items envelope', async () => {
  reply = { body: { items: [zone] } };
  assert.deepEqual(await zones.getAll(), [zone]);
});
test('GET /orders consumes the canonical items envelope', async () => {
  reply = { body: { items: [order] } };
  assert.deepEqual(await orders.getAll(), [order]);
});
test('valid empty lists stay empty', async () => {
  reply = { body: { items: [] } };
  assert.deepEqual(await zones.getAll(), []);
  assert.deepEqual(await orders.getAll(), []);
});
for (const body of [{ data: [] }, { items: null }, { items: [{}] }, null]) {
  test(`incompatible list payload fails explicitly: ${JSON.stringify(body)}`, async () => {
    reply = { body };
    await assert.rejects(zones.getAll(), /contrato/i);
    await assert.rejects(orders.getAll(), /contrato/i);
  });
}
for (const status of [404, 500, 503]) {
  test(`HTTP ${status} is never interpreted as an empty list`, async () => {
    reply = { status, body: { code: 'PERSISTENCE_UNAVAILABLE', message: 'Servicio no disponible' } };
    const isExpected = error => error instanceof HttpError && error.status === status && error.message === 'Servicio no disponible';
    await assert.rejects(zones.getAll(), isExpected);
    await assert.rejects(orders.getAll(), isExpected);
  });
}
test('non JSON error preserves its HTTP status and body', async () => {
  reply = { status: 502, type: 'text/plain', body: 'Gateway unavailable' };
  await assert.rejects(client.get('/orders'), error => error instanceof HttpError && error.status === 502 && error.details === 'Gateway unavailable');
});
test('invalid JSON error preserves its HTTP status and body', async () => {
  reply = { status: 503, body: '{broken' };
  await assert.rejects(client.get('/orders'), error => error instanceof HttpError && error.status === 503 && error.details === '{broken');
});
test('POST sends JSON and only the registration fields', async () => {
  reply = { status: 201, body: order };
  assert.deepEqual(await orders.create({ ...order, status: 'entregado' }), order);
  assert.equal(received.contentType, 'application/json');
  assert.deepEqual(received.body, { zoneId: order.zoneId, deliveryAddress: 'A', deliveryDate: order.deliveryDate, deliveryTime: order.deliveryTime });
});
test('invalid creation response fails at the HTTP boundary', async () => {
  reply = { status: 201, body: { id: 'invalid' } };
  await assert.rejects(zones.create({ name: 'Centro' }), /contrato/i);
  await assert.rejects(orders.create(order), /contrato/i);
});
test('query filters use the API parameter names', async () => {
  reply = { body: { items: [] } };
  await orders.getAll({ deliveryDate: '2099-10-20', zoneId: zone.id });
  const url = new URL(received.url, 'http://localhost');
  assert.equal(url.searchParams.get('deliveryDate'), '2099-10-20');
  assert.equal(url.searchParams.get('zoneId'), zone.id);
});

test('slow requests time out instead of leaving the UI loading indefinitely', async () => {
  reply = { delay: 150, body: { items: [] } };
  const bounded = new FetchHttpClient(baseUrl, 20);
  await assert.rejects(bounded.get('/zones'), error => error instanceof HttpError && error.statusText === 'TimeoutError');
});

test('a timed out write reports an unknown outcome and is not retried', async () => {
  reply = { delay: 150, status: 201, body: order };
  let requests = 0;
  const listener = () => { ++requests; };
  server.on('request', listener);
  try {
    const bounded = new FetchHttpClient(baseUrl, 20);
    await assert.rejects(bounded.post('/orders', order), /confirmación.*listado/i);
    assert.equal(requests, 1);
  } finally { server.off('request', listener); }
});

for (const status of [201, 503]) {
  test(`timeout reading the POST body after HTTP ${status} preserves the unknown outcome warning`, async () => {
    reply = { flushHeaders: true, delay: 200, status, body: order };
    let requests = 0;
    const listener = () => { ++requests; };
    server.on('request', listener);
    try {
      const bounded = new FetchHttpClient(baseUrl, 60);
      await assert.rejects(bounded.post('/orders', order), error => error instanceof HttpError && error.statusText === 'TimeoutError' && /confirmación.*listado/i.test(error.message));
      assert.equal(requests, 1);
    } finally { server.off('request', listener); }
  });
}

test('HTTP 204 completes without attempting to parse a missing JSON body', async () => {
  reply = { status: 204, body: '' };
  assert.equal(await client.get('/empty'), undefined);
});

test('successful non JSON responses retain their text body', async () => {
  reply = { status: 200, type: 'text/plain', body: 'ready' };
  assert.equal(await client.get('/text'), 'ready');
});
```

## GPIS-proyecto-final-ultima-milla-frontend/test/validation.test.mjs

```javascript
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createServer } from 'vite';

let vite;
let validateOrder;
let validateZoneName;
const input = { zoneId: 'a0000000-0000-4000-8000-000000000001', deliveryAddress: 'A', deliveryDate: '2099-10-20', deliveryTime: '14:30' };
before(async () => {
  vite = await createServer({ server: { middlewareMode: true, hmr: false }, appType: 'custom' });
  ({ validateOrder } = await vite.ssrLoadModule('/src/features/orders/domain/order.ts'));
  ({ validateZoneName } = await vite.ssrLoadModule('/src/features/zones/domain/zone.ts'));
});
after(async () => { await vite?.close(); });
test('client accepts nonempty text allowed by the API without invented length limits', () => {
  assert.equal(validateZoneName('A').isValid, true);
  assert.equal(validateZoneName('A'.repeat(60)).isValid, true);
  assert.equal(validateOrder(input).isValid, true);
  assert.equal(validateOrder({ ...input, deliveryAddress: 'A'.repeat(160) }).isValid, true);
});
for (const deliveryDate of ['2026-02-30', '2025-02-29', '0000-01-01', '2026-13-01']) {
  test(`rejects impossible calendar date ${deliveryDate}`, () => {
    assert.equal(validateOrder({ ...input, deliveryAddress: 'Av. Principal 123', deliveryDate }).isValid, false);
  });
}
test('accepts leap day and rejects empty inputs, malformed UUID and invalid time', () => {
  assert.equal(validateOrder({ ...input, deliveryDate: '2028-02-29' }).isValid, true);
  assert.equal(validateOrder({ ...input, zoneId: 'not-a-uuid' }).isValid, false);
  assert.equal(validateOrder({ ...input, deliveryTime: '24:00' }).isValid, false);
  assert.equal(validateOrder({ ...input, deliveryAddress: ' ' }).isValid, false);
  assert.equal(validateZoneName(' ').isValid, false);
});
```

## GPIS-proyecto-final-ultima-milla-frontend/.github/workflows/ci.yml

```yaml
name: CI
on:
  pull_request:
  push:
    branches: [develop, main]
permissions:
  contents: read
concurrency:
  group: ci-${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true
jobs:
  checks:
    runs-on: ubuntu-latest
    timeout-minutes: 15
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version-file: .nvmrc
          cache: npm
      - run: npm ci
        env:
          CYPRESS_INSTALL_BINARY: "0"
      - name: Check application types
        run: npm run typecheck
      - name: Lint
        run: npm run lint
      - name: Build
        run: npm run build
      - name: HTTP and DOM regressions with measured coverage
        run: npm run test:coverage
  system:
    runs-on: ubuntu-latest
    timeout-minutes: 20
    steps:
      - uses: actions/checkout@v4
      - name: Read pinned backend revision
        id: backend
        run: |
          node --input-type=module -e "import fs from 'node:fs'; const p=JSON.parse(fs.readFileSync('.ci/integration.json')); if(!/^[0-9a-f]{40}$/.test(p.backendCommit)) throw Error('Invalid backend revision'); fs.appendFileSync(process.env.GITHUB_OUTPUT, 'repository='+p.backendRepository+'\nrevision='+p.backendCommit+'\n');"
      - name: Require cross repository read credential
        env:
          REPOSITORY_TOKEN: ${{ secrets.SPRINT_REPOSITORY_TOKEN }}
        run: test -n "$REPOSITORY_TOKEN" || { echo 'Configure SPRINT_REPOSITORY_TOKEN with read access to the private backend repository'; exit 1; }
      - uses: actions/checkout@v4
        with:
          repository: ${{ steps.backend.outputs.repository }}
          ref: ${{ steps.backend.outputs.revision }}
          token: ${{ secrets.SPRINT_REPOSITORY_TOKEN }}
          path: .integration/backend
          persist-credentials: false
      - uses: actions/setup-node@v4
        with:
          node-version-file: .nvmrc
          cache: npm
      - run: npm ci
      - name: Build backend
        working-directory: .integration/backend
        run: npm ci && npm run build && node scripts/verify-database-artifact.mjs
      - name: Extract canonical database package
        run: python3 -m zipfile -e .integration/backend/.ci/database-package.zip "$RUNNER_TEMP/sprint-database"
      - name: Cypress against real API and PostgreSQL
        run: xvfb-run -a npm run test:e2e:system
        env:
          BACKEND_DIR: ${{ github.workspace }}/.integration/backend
          BACKEND_COMMIT: ${{ steps.backend.outputs.revision }}
          DATABASE_PACKAGE_DIR: ${{ runner.temp }}/sprint-database
      - uses: actions/upload-artifact@v4
        if: always()
        with:
          name: cp-015-evidence
          path: reports/e2e
          if-no-files-found: error
```

## GPIS-proyecto-final-ultima-milla-frontend/.github/workflows/sonar.yml

```yaml
name: Sonar quality gate
on:
  workflow_dispatch:
  pull_request:
  push:
    branches: [develop, main]
permissions:
  contents: read
concurrency:
  group: sonar-${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true
jobs:
  sonar:
    runs-on: ubuntu-latest
    timeout-minutes: 15
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: actions/setup-node@v4
        with:
          node-version-file: .nvmrc
          cache: npm
      - run: npm ci
        env:
          CYPRESS_INSTALL_BINARY: "0"
      - name: Measure frontend coverage
        run: npm run test:coverage
      - name: Validate server configuration
        env:
          SONAR_HOST_URL: ${{ secrets.SONAR_HOST_URL }}
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
        run: test -n "$SONAR_HOST_URL" && test -n "$SONAR_TOKEN"
      - name: Analyze and wait for quality gate
        env:
          SONAR_HOST_URL: ${{ secrets.SONAR_HOST_URL }}
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
        run: |
          docker run --rm -e SONAR_HOST_URL -e SONAR_TOKEN --mount "type=bind,src=$GITHUB_WORKSPACE,dst=/usr/src" sonarsource/sonar-scanner-cli@sha256:a3f4215076706c95a17a68c19322ee916e40a3acd081a8c1a1e839e0194afa57 "-Dsonar.scm.revision=$GITHUB_SHA" -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=180
```

## GPIS-proyecto-final-ultima-milla-backend/src/bootstrap/create-persisted-app.ts

```typescript
import { createApp } from './create-app.js';
import type { createDatabaseClient } from './database.js';
import { PrismaZoneRepository } from '../modules/zones/infrastructure/postgres/prisma-zone.repository.js';
import { PrismaOrderRepository } from '../modules/orders/infrastructure/postgres/prisma-order.repository.js';
import { logisticaOrderSql } from '../modules/orders/infrastructure/postgres/logistica-order.sql.js';
import { PrismaOrderZoneLookup } from '../modules/orders/infrastructure/postgres/prisma-order-zone.lookup.js';

export function createPersistedApp(database: ReturnType<typeof createDatabaseClient>, webOrigin: string) {
  return createApp({ webOrigin,
    zoneRepository: new PrismaZoneRepository(database),
    orderRepository: new PrismaOrderRepository(database, logisticaOrderSql),
    orderZoneLookup: new PrismaOrderZoneLookup(database),
  });
}
```

## GPIS-proyecto-final-ultima-milla-backend/scripts/run-postgres-integration.mjs

```javascript
import { spawnSync } from 'node:child_process';
import process from 'node:process';
import { mkdtempSync, mkdirSync, readFileSync, writeFileSync, unlinkSync, rmdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { resolve, join } from 'node:path';
import { URL } from 'node:url';
import { verifyDatabasePackage } from './verify-database-package.mjs';

const packagePath = process.env.DATABASE_PACKAGE_DIR;
verifyDatabasePackage(packagePath);
const manifest = JSON.parse(readFileSync(new URL('../.ci/database-package.json', import.meta.url), 'utf8'));
process.env.POSTGRES_IMAGE ??= manifest.postgresImage;
if (!/@sha256:[a-f0-9]{64}$/.test(process.env.POSTGRES_IMAGE)) {
  throw new Error('POSTGRES_IMAGE debe identificar una imagen inmutable por digest SHA-256.');
}
const project = `logistica_api_${process.pid}_${Date.now()}`;
const temp = mkdtempSync(join(tmpdir(), 'logistica-api-'));
const override = join(temp, 'ports.yaml');
writeFileSync(override, 'services:\n  postgres:\n    ports:\n      - "127.0.0.1::5432"\n');
const docker = process.platform === 'win32' ? 'docker.exe' : 'docker';
const args = ['compose','-p',project,'-f',resolve(packagePath,'compose.test.yaml'),'-f',override];
function run(command, commandArgs, capture = false, env = process.env, timeout = 180_000) {
  const result = spawnSync(command,commandArgs,{stdio:capture?'pipe':'inherit',encoding:'utf8',env,timeout});
  if (result.error || result.status !== 0) {
    if (capture) process.stderr.write(result.stderr ?? '');
    throw new Error(`Falló ${command}; código ${result.status ?? 'sin salida'}.`);
  }
  return result.stdout?.trim();
}
let started = false;
try {
  // Original image, init, migrations, roles and SQL tests; only publish a temporary host port.
  started = true;
  run(docker,[...args,'up','-d','--wait','postgres']);
  // The original concurrency runner opens new admin sessions; choose their schema per session.
  run(docker,[...args,'run','--rm','-e','PGOPTIONS=-csearch_path=logistica,pg_catalog','tests']);
  const address = run(docker,[...args,'port','postgres','5432'],true);
  const match = /^127\.0\.0\.1:(\d+)$/.exec(address ?? '');
  if (!match) throw new Error('La base de pruebas debe publicar únicamente localhost.');
  const container = run(docker,[...args,'ps','-q','postgres'],true);
  const env = {
    ...process.env,
    TEST_DATABASE_URL:`postgresql://logistica_app:app_test_only@127.0.0.1:${match[1]}/logistica_test`,
    TEST_DATABASE_CONTAINER:container,
    TEST_DATABASE_PROJECT:project,
  };
  const delimiter = process.argv.indexOf('--');
  if (delimiter >= 0) {
    const [command, ...commandArgs] = process.argv.slice(delimiter + 1);
    if (!command) throw new Error('Falta el comando consumidor del ambiente PostgreSQL.');
    run(command, commandArgs, false, env, 600_000);
  } else {
    mkdirSync('reports', { recursive: true });
    run(process.execPath,['--experimental-vm-modules','node_modules/jest/bin/jest.js','--config','jest.integration.config.js','--runInBand','--json','--outputFile','reports/postgres.json'],false,env);
  }
} finally {
  try {
    if (started) run(docker,[...args,'down']);
  } finally {
    unlinkSync(override);
    rmdirSync(temp);
  }
}
```

## GPIS-proyecto-final-ultima-milla-backend/scripts/verify-database-artifact.mjs

```javascript
import { URL } from 'node:url';
import process from 'node:process';
import { readFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
const manifest = JSON.parse(readFileSync(new URL('../.ci/database-package.json', import.meta.url), 'utf8'));
const bytes = readFileSync(new URL('../.ci/database-package.zip', import.meta.url));
if (createHash('sha256').update(bytes).digest('hex') !== manifest.sha256) throw new Error('El artefacto DB no coincide con su hash.');
process.stdout.write(`Paquete DB verificado: ${manifest.sha256}\n`);
```

## GPIS-proyecto-final-ultima-milla-backend/.github/workflows/ci.yml

```yaml
name: CI
on:
  pull_request:
  push:
    branches: [develop, main]
permissions:
  contents: read
concurrency:
  group: ci-${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true
jobs:
  checks:
    runs-on: ubuntu-latest
    timeout-minutes: 15
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version-file: .nvmrc
          cache: npm
      - run: npm ci
      - name: Check application types
        run: npm run typecheck
      - name: Lint
        run: npm run lint
      - name: Build
        run: npm run build
      - name: Unit regressions
        run: npm run test:unit
      - name: Check test types
        run: npm run typecheck:test
      - name: HTTP regressions (in memory; PostgreSQL acceptance runs separately)
        run: npm run test:integration
      - name: Verify canonical database artifact
        run: node scripts/verify-database-artifact.mjs
      - name: Extract unchanged database package
        run: python3 -m zipfile -e .ci/database-package.zip "$RUNNER_TEMP/sprint-database"
      - name: Real PostgreSQL integration and SQL invariants
        run: npm run test:integration:postgres
        env:
          DATABASE_PACKAGE_DIR: ${{ runner.temp }}/sprint-database
      - uses: actions/upload-artifact@v4
        if: always()
        with:
          name: postgres-integration-evidence
          path: reports/postgres.json
          if-no-files-found: error
```

## GPIS-proyecto-final-ultima-milla-backend/.github/workflows/sonar.yml

```yaml
name: Sonar quality gate
on:
  workflow_dispatch:
  pull_request:
  push:
    branches: [develop, main]
permissions:
  contents: read
concurrency:
  group: sonar-${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true
jobs:
  sonar:
    runs-on: ubuntu-latest
    timeout-minutes: 15
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: actions/setup-node@v4
        with:
          node-version-file: .nvmrc
          cache: npm
      - run: npm ci
        env:
          CYPRESS_INSTALL_BINARY: "0"
      - name: Validate server configuration
        env:
          SONAR_HOST_URL: ${{ secrets.SONAR_HOST_URL }}
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
        run: test -n "$SONAR_HOST_URL" && test -n "$SONAR_TOKEN"
      - name: Analyze and wait for quality gate
        env:
          SONAR_HOST_URL: ${{ secrets.SONAR_HOST_URL }}
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
        run: |
          docker run --rm -e SONAR_HOST_URL -e SONAR_TOKEN --mount "type=bind,src=$GITHUB_WORKSPACE,dst=/usr/src" sonarsource/sonar-scanner-cli@sha256:a3f4215076706c95a17a68c19322ee916e40a3acd081a8c1a1e839e0194afa57 "-Dsonar.scm.revision=$GITHUB_SHA" -Dsonar.qualitygate.wait=true -Dsonar.qualitygate.timeout=180
```
