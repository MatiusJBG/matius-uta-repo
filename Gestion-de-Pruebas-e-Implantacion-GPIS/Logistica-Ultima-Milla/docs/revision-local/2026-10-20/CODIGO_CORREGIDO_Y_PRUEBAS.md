# Código corregido y pruebas completas · 20/10/2026

Fuentes funcionales y suites guardadas en las ramas locales fix/sprint-01-review. Consultar el informe pre-merge para evidencia y límites de aceptación.

## GPIS-proyecto-final-ultima-milla-backend/.github/workflows/ci.yml

```yaml
name: CI
on:
  pull_request:
  push:
    branches: [develop, master, main]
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
```

## GPIS-proyecto-final-ultima-milla-backend/src/bootstrap/config.ts

```typescript
export interface AppConfig {
  readonly port: number;
  readonly webOrigin: string;
  readonly databaseUrl?: string;
}

export function loadConfig(environment: NodeJS.ProcessEnv): AppConfig {
  const port = Number(environment.PORT ?? '3000');
  const webOrigin = environment.WEB_ORIGIN ?? 'http://127.0.0.1:5173';

  if (!Number.isInteger(port) || port < 1 || port > 65_535) {
    throw new Error('PORT debe ser un entero entre 1 y 65535.');
  }

  let parsedOrigin: URL;
  try {
    parsedOrigin = new URL(webOrigin);
  } catch {
    throw new Error('WEB_ORIGIN debe ser un origen HTTP/HTTPS válido.');
  }

  if (!['http:', 'https:'].includes(parsedOrigin.protocol) || parsedOrigin.origin !== webOrigin) {
    throw new Error('WEB_ORIGIN debe contener únicamente el origen HTTP/HTTPS, sin ruta.');
  }

  const databaseUrl = environment.DATABASE_URL;
  if (databaseUrl) {
    let parsedDatabase: URL;
    try { parsedDatabase = new URL(databaseUrl); } catch {
      throw new Error('DATABASE_URL debe ser una conexión PostgreSQL válida.');
    }
    if (!['postgres:', 'postgresql:'].includes(parsedDatabase.protocol) || parsedDatabase.username !== 'logistica_app') {
      throw new Error('La API requiere una conexión PostgreSQL con el rol logistica_app.');
    }
  }
  return { port, webOrigin, ...(databaseUrl ? { databaseUrl } : {}) };
}
```

## GPIS-proyecto-final-ultima-milla-backend/src/modules/zones/application/ports/zone.repository.port.ts

```typescript
import type { Zone, NewZone } from '../../domain/zone.entity.js';

export interface ZoneRepository {
  create(zone: NewZone): Promise<Zone>;
  findById(id: string): Promise<Zone | null>;
  findByName(name: string): Promise<Zone | null>;
  findAll(): Promise<readonly Zone[]>;
}
```

## GPIS-proyecto-final-ultima-milla-backend/src/modules/zones/application/use-cases/create-zone.use-case.ts

```typescript
import { Zone } from '../../domain/zone.entity.js';
import { ZoneConflictError } from '../../domain/zone.errors.js';
import type { ZoneRepository } from '../ports/zone.repository.port.js';

export interface CreateZoneCommand {
  readonly name: string;
}

export class CreateZoneUseCase {
  constructor(private readonly zoneRepository: ZoneRepository) {}

  async execute(command: CreateZoneCommand): Promise<Zone> {
    const zone = Zone.prepare({ name: command.name });

    const existingZone = await this.zoneRepository.findByName(zone.name);
    if (existingZone !== null) {
      throw new ZoneConflictError(`Ya existe una zona registrada con el nombre '${zone.name}'.`);
    }

    return await this.zoneRepository.create(zone);
  }
}
```

## GPIS-proyecto-final-ultima-milla-backend/src/modules/zones/domain/zone.entity.ts

```typescript
import { ZoneValidationError } from './zone.errors.js';

const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export interface NewZone { readonly name: string; }
export interface ZoneProperties extends NewZone {
  readonly id: string;
  readonly createdAt: Date;
  readonly updatedAt: Date;
}
export interface ZoneDto {
  readonly id: string;
  readonly name: string;
  readonly createdAt: string;
  readonly updatedAt: string;
}

export class Zone {
  private constructor(private readonly properties: ZoneProperties) {}

  get id(): string { return this.properties.id; }
  get name(): string { return this.properties.name; }
  get createdAt(): Date { return new Date(this.properties.createdAt); }
  get updatedAt(): Date { return new Date(this.properties.updatedAt); }

  static prepare(properties: NewZone): NewZone {
    if (typeof properties.name !== 'string' || properties.name.trim().length === 0) {
      throw new ZoneValidationError('El nombre de la zona debe ser un texto no vacío.');
    }
    return { name: properties.name.trim() };
  }

  // Rehydration requires persisted metadata; the domain never generates IDs or reads the clock.
  static create(properties: ZoneProperties): Zone {
    const { name } = Zone.prepare(properties);
    if (typeof properties.id !== 'string' || !UUID_REGEX.test(properties.id)) {
      throw new ZoneValidationError('El identificador de la zona debe ser un UUID válido.');
    }
    if (!(properties.createdAt instanceof Date) || !Number.isFinite(properties.createdAt.getTime()) ||
        !(properties.updatedAt instanceof Date) || !Number.isFinite(properties.updatedAt.getTime()) ||
        properties.updatedAt.getTime() < properties.createdAt.getTime()) {
      throw new ZoneValidationError('Los metadatos de fecha de la zona son inválidos.');
    }
    return new Zone({ id: properties.id, name, createdAt: new Date(properties.createdAt), updatedAt: new Date(properties.updatedAt) });
  }

  toJSON(): ZoneDto {
    return { id: this.id, name: this.name, createdAt: this.createdAt.toISOString(), updatedAt: this.updatedAt.toISOString() };
  }
}
```

## GPIS-proyecto-final-ultima-milla-backend/src/modules/zones/infrastructure/postgres/in-memory-zone.repository.ts

```typescript
import { randomUUID } from 'node:crypto';
import { Zone, type NewZone } from '../../domain/zone.entity.js';
import { ZoneConflictError } from '../../domain/zone.errors.js';
import type { ZoneRepository } from '../../application/ports/zone.repository.port.js';

export class InMemoryZoneRepository implements ZoneRepository {
  private readonly zones = new Map<string, Zone>();

  async create(input: NewZone): Promise<Zone> {
    const prepared = Zone.prepare(input);
    const now = new Date();
    const zone = Zone.create({ ...prepared, id: randomUUID(), createdAt: now, updatedAt: now });
    for (const existing of this.zones.values()) {
      if (existing.name.toLowerCase() === zone.name.toLowerCase()) {
        throw new ZoneConflictError(`Ya existe una zona registrada con el nombre '${zone.name}'.`);
      }
    }

    this.zones.set(zone.id, zone);
    return zone;
  }

  async findById(id: string): Promise<Zone | null> {
    return this.zones.get(id) ?? null;
  }

  async findByName(name: string): Promise<Zone | null> {
    const target = name.toLowerCase();
    for (const zone of this.zones.values()) {
      if (zone.name.toLowerCase() === target) {
        return zone;
      }
    }
    return null;
  }

  async findAll(): Promise<readonly Zone[]> {
    return Array.from(this.zones.values()).sort((a, b) => a.name.localeCompare(b.name));
  }

  clear(): void {
    this.zones.clear();
  }
}
```

## GPIS-proyecto-final-ultima-milla-backend/src/modules/zones/infrastructure/postgres/prisma-zone.repository.ts

```typescript
import { Zone, type NewZone } from '../../domain/zone.entity.js';
import { ZoneConflictError, PersistenceUnavailableError } from '../../domain/zone.errors.js';
import type { ZoneRepository } from '../../application/ports/zone.repository.port.js';
import type { PrismaDatabaseClient, PrismaQueryClient } from '../../../../infrastructure/postgres/prisma-client.port.js';

export interface PrismaZoneRecord {
  readonly id: string;
  readonly name: string;
  readonly createdAt: Date;
  readonly updatedAt: Date;
}
export type PrismaClientLike = PrismaDatabaseClient;

function mapZone(record: PrismaZoneRecord): Zone {
  return Zone.create({id:record.id,name:record.name,createdAt:record.createdAt,updatedAt:record.updatedAt});
}

export class PrismaZoneRepository implements ZoneRepository {
  constructor(private readonly prisma: PrismaClientLike) {}

  async create(zone: NewZone): Promise<Zone> {
    try {
      return await this.prisma.$transaction(async (client) => {
        const ids = await client.$queryRaw<readonly {id:string}[]>`SELECT logistica.create_zone(${zone.name}::text) AS id`;
        if (ids.length !== 1 || !ids[0]) throw new PersistenceUnavailableError();
        const created = await this.getById(client, ids[0].id);
        if (!created) throw new PersistenceUnavailableError();
        return created;
      });
    } catch (error: unknown) { this.handleError(error); }
  }

  async findById(id: string): Promise<Zone | null> {
    try { return await this.getById(this.prisma, id); }
    catch (error: unknown) { this.handleError(error); }
  }

  async findByName(name: string): Promise<Zone | null> {
    try {
      const rows = await this.prisma.$queryRaw<readonly PrismaZoneRecord[]>`
        SELECT id,name,created_at AS "createdAt",updated_at AS "updatedAt"
        FROM logistica.zones WHERE lower(btrim(name))=lower(btrim(${name}::text)) LIMIT 1`;
      return rows[0] ? mapZone(rows[0]) : null;
    } catch (error: unknown) { this.handleError(error); }
  }

  async findAll(): Promise<readonly Zone[]> {
    try {
      const rows = await this.prisma.$queryRaw<readonly PrismaZoneRecord[]>`
        SELECT id,name,created_at AS "createdAt",updated_at AS "updatedAt" FROM logistica.zones ORDER BY name,id`;
      return rows.map(mapZone);
    } catch (error: unknown) { this.handleError(error); }
  }

  private async getById(client: PrismaQueryClient, id: string): Promise<Zone | null> {
    const rows = await client.$queryRaw<readonly PrismaZoneRecord[]>`
      SELECT id,name,created_at AS "createdAt",updated_at AS "updatedAt" FROM logistica.zones WHERE id=${id}::uuid`;
    return rows[0] ? mapZone(rows[0]) : null;
  }

  private handleError(error: unknown): never {
    if (error instanceof ZoneConflictError || error instanceof PersistenceUnavailableError) throw error;
    const detail = error as {code?:unknown;meta?:{code?:unknown;driverAdapterError?:{cause?:{originalCode?:unknown}}}} | null;
    const codes = new Set([detail?.code,detail?.meta?.code,detail?.meta?.driverAdapterError?.cause?.originalCode]);
    if (codes.has('P2002') || codes.has('23505')) throw new ZoneConflictError();
    throw new PersistenceUnavailableError();
  }
}
```

## GPIS-proyecto-final-ultima-milla-backend/test/integration/health.test.ts

```typescript
import request from 'supertest';
import { createApp } from '../../src/bootstrap/create-app.js';
import { loadConfig } from '../../src/bootstrap/config.js';

describe('Integration Test Harness - Health Check', () => {
  const app = createApp({ webOrigin: 'http://localhost:5173' });

  it('GET /health returns 200 with status ok', async () => {
    const response = await request(app).get('/health');

    expect(response.status).toBe(200);
    expect(response.body).toEqual({ status: 'ok' });
  });
});

describe('CORS con la configuración local predeterminada', () => {
  const app = createApp(loadConfig({}));

  it('acepta el preflight del origen que usa Vite', async () => {
    const response = await request(app).options('/zones')
      .set('Origin', 'http://127.0.0.1:5173')
      .set('Access-Control-Request-Method', 'POST');
    expect(response.status).toBe(204);
    expect(response.headers['access-control-allow-origin']).toBe('http://127.0.0.1:5173');
  });

  it('rechaza el preflight de un origen diferente sin wildcard', async () => {
    const response = await request(app).options('/zones').set('Origin', 'https://untrusted.example');
    expect(response.status).toBe(403);
    expect(response.headers['access-control-allow-origin']).toBeUndefined();
  });
});
```

## GPIS-proyecto-final-ultima-milla-backend/test/integration/orders.integration.test.ts

```typescript
import request from 'supertest';
import { createApp } from '../../src/bootstrap/create-app.js';
import type { ZoneRepository } from '../../src/modules/zones/application/ports/zone.repository.port.js';
import type { OrderRepository } from '../../src/modules/orders/application/ports/order.repository.port.js';
import { integrationRepositories, closeIntegrationDatabase, realDatabase, loadRepresentativeFixture, setTestZoneInactive } from './database.fixture.js';
import { Zone } from '../../src/modules/zones/domain/zone.entity.js';

describe('Suite de Integración API / Persistencia - Pedidos', () => {
  let zoneRepository: ZoneRepository;
  let orderRepository: OrderRepository;
  let app: ReturnType<typeof createApp>;
  let validZone: Zone;

  beforeEach(async () => {
    const repositories = integrationRepositories();
    zoneRepository = repositories.zoneRepository;
    orderRepository = repositories.orderRepository;

    app = createApp({
      webOrigin: 'http://localhost:5173',
      zoneRepository,
      orderRepository,
      orderZoneLookup: repositories.orderZoneLookup,
    });

    // Zona válida base para las pruebas de pedidos
    validZone = await zoneRepository.create(Zone.prepare({ name: 'Centro' }));
  });

  afterAll(closeIntegrationDatabase);

  describe('S1-CP-005 · Pedidos: registro y validación integrada', () => {
    it('debe registrar y recuperar un pedido válido con código 201, estado pendiente y datos íntegros', async () => {
      const orderPayload = {
        zoneId: validZone.id,
        deliveryAddress: 'Av. 9 de Octubre 123 y Malecón',
        deliveryDate: new Intl.DateTimeFormat('en-CA', {
          timeZone: 'America/Guayaquil', year: 'numeric', month: '2-digit', day: '2-digit',
        }).format(new Date(Date.now() + 2 * 86_400_000)),
        deliveryTime: '14:30',
      };

      const createResponse = await request(app)
        .post('/orders')
        .send(orderPayload)
        .set('Content-Type', 'application/json');

      expect(createResponse.status).toBe(201);
      expect(createResponse.body).toHaveProperty('id');
      expect(createResponse.body.zoneId).toBe(validZone.id);
      expect(createResponse.body.deliveryAddress).toBe('Av. 9 de Octubre 123 y Malecón');
      expect(createResponse.body.deliveryDate).toBe(orderPayload.deliveryDate);
      expect(createResponse.body.deliveryTime).toBe('14:30');
      expect(createResponse.body.status).toBe('pendiente');
      expect(createResponse.body).toHaveProperty('createdAt');
      expect(createResponse.body).toHaveProperty('updatedAt');

      const orderId = createResponse.body.id;

      // Recuperar el pedido por API (GetOrder)
      const getResponse = await request(app).get(`/orders/${orderId}`);
      expect(getResponse.status).toBe(200);
      expect(getResponse.body.id).toBe(orderId);
      expect(getResponse.body.zoneId).toBe(validZone.id);
      expect(getResponse.body.status).toBe('pendiente');
    });

    describe('Variantes inválidas rechazadas con 400 y VALIDATION_ERROR', () => {
      it.each(['zoneId', 'deliveryAddress', 'deliveryDate', 'deliveryTime'])('rechaza el campo ausente %s sin persistir', async (field) => {
        const payload: Record<string, unknown> = {zoneId:validZone.id,deliveryAddress:'Dirección',deliveryDate:'2026-10-20',deliveryTime:'10:00'};
        delete payload[field];
        const result = await request(app).post('/orders').send(payload);
        expect(result.status).toBe(400);
        expect(result.body.code).toBe('VALIDATION_ERROR');
        expect((await request(app).get('/orders')).body.items).toHaveLength(0);
      });

      it.each(['null', '[]', '{'])('rechaza cuerpo JSON inválido %s sin persistir', async (body) => {
        const result = await request(app).post('/orders').set('Content-Type','application/json').send(body);
        expect(result.status).toBe(400);
        expect(result.body.code).toBe('VALIDATION_ERROR');
        expect((await request(app).get('/orders')).body.items).toHaveLength(0);
      });

      it('debe rechazar cuando la dirección de entrega está vacía', async () => {
        const response = await request(app)
          .post('/orders')
          .send({
            zoneId: validZone.id,
            deliveryAddress: '   ',
            deliveryDate: '2026-10-20',
            deliveryTime: '14:30',
          });

        expect(response.status).toBe(400);
        expect(response.body.code).toBe('VALIDATION_ERROR');

        // Comprobar rechazo sin persistencia
        const listResponse = await request(app).get('/orders');
        expect(listResponse.body.items).toHaveLength(0);
      });

      it.each([
        ['la fecha de entrega tiene formato inválido', '20-10-2026', '14:30'],
        ['la fecha de entrega no existe en el calendario', '2026-02-31', '14:30'],
        ['la hora de entrega tiene formato inválido', '2026-10-20', '25:99'],
      ])('debe rechazar cuando %s', async (_description, deliveryDate, deliveryTime) => {
        const response = await request(app)
          .post('/orders')
          .send({
            zoneId: validZone.id,
            deliveryAddress: 'Calle Falsa 123',
            deliveryDate,
            deliveryTime,
          });

        expect(response.status).toBe(400);
        expect(response.body.code).toBe('VALIDATION_ERROR');
      });

      it('debe rechazar cuando el zoneId no es un UUID válido', async () => {
        const response = await request(app)
          .post('/orders')
          .send({
            zoneId: 'no-es-uuid',
            deliveryAddress: 'Calle Falsa 123',
            deliveryDate: '2026-10-20',
            deliveryTime: '14:30',
          });

        expect(response.status).toBe(400);
        expect(response.body.code).toBe('VALIDATION_ERROR');
      });
    });

    describe('Zona inexistente rechazada con 404 y ZONE_NOT_FOUND', () => {
      it('debe rechazar con 404 cuando la zona no existe en la persistencia', async () => {
        const nonExistentZoneId = 'b0000000-0000-4000-8000-000000000000';

        const response = await request(app)
          .post('/orders')
          .send({
            zoneId: nonExistentZoneId,
            deliveryAddress: 'Av. Las Lomas 456',
            deliveryDate: '2026-10-20',
            deliveryTime: '10:00',
          });

        expect(response.status).toBe(404);
        expect(response.body.code).toBe('ZONE_NOT_FOUND');

        // Verificar que no se guardó el pedido
        const listResponse = await request(app).get('/orders');
        expect(listResponse.body.items).toHaveLength(0);
      });
    });
  });

  describe('S1-CP-010 · Recepción de pedidos para hoy', () => {
    (realDatabase ? it : it.skip)('rechaza una entrega pasada con VALIDATION_ERROR sin insertar', async () => {
      const yesterday = new Intl.DateTimeFormat('en-CA',{timeZone:'America/Guayaquil',year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date(Date.now()-86_400_000));
      const result = await request(app).post('/orders').send({zoneId:validZone.id,deliveryAddress:'Dirección',deliveryDate:yesterday,deliveryTime:'10:00'});
      expect(result.status).toBe(400);
      expect(result.body.code).toBe('VALIDATION_ERROR');
      expect((await request(app).get('/orders')).body.items).toHaveLength(0);
    });

    (realDatabase ? it : it.skip)('rechaza una zona inactiva sin insertar', async () => {
      setTestZoneInactive(validZone.id);
      const result = await request(app).post('/orders').send({zoneId:validZone.id,deliveryAddress:'Dirección',deliveryDate:'2026-10-20',deliveryTime:'10:00'});
      expect(result.status).toBe(409);
      expect(result.body.code).toBe('DATA_CONFLICT');
      expect((await request(app).get('/orders')).body.items).toHaveLength(0);
    });

    it('debe registrar y persistir un pedido con entrega para el día de hoy (America/Guayaquil)', async () => {
      // Obtener el día actual de negocio en la zona horaria America/Guayaquil
      const todayInGuayaquil = new Intl.DateTimeFormat('en-CA', {
        timeZone: 'America/Guayaquil',
        year: 'numeric',
        month: '2-digit',
        day: '2-digit',
      }).format(new Date());

      const orderPayload = {
        zoneId: validZone.id,
        deliveryAddress: 'Av. Francisco de Orellana 500',
        deliveryDate: todayInGuayaquil,
        deliveryTime: '16:00',
      };

      const createResponse = await request(app)
        .post('/orders')
        .send(orderPayload);

      expect(createResponse.status).toBe(201);
      expect(createResponse.body.deliveryDate).toBe(todayInGuayaquil);
      expect(createResponse.body.status).toBe('pendiente');

      const orderId = createResponse.body.id;
      const getResponse = await request(app).get(`/orders/${orderId}`);
      expect(getResponse.status).toBe(200);
      expect(getResponse.body.deliveryDate).toBe(todayInGuayaquil);
    });
  });

  describe('S1-CP-009 · Recuperación y filtros de pedidos con Fixture representativa', () => {
    it('conserva creación y entrega por separado e ignora metadatos del cliente', async () => {
      const futureDate = new Intl.DateTimeFormat('en-CA',{timeZone:'America/Guayaquil',year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date(Date.now()+2*86_400_000));
      const before = Date.now();
      const result = await request(app).post('/orders').send({zoneId:validZone.id,deliveryAddress:"Dirección '; DROP TABLE logistica.orders; --",deliveryDate:futureDate,deliveryTime:'14:30',status:'entregado',createdAt:'1990-01-01T00:00:00.000Z',id:'b0000000-0000-4000-8000-000000000000'});
      expect(result.status).toBe(201);
      expect(result.body.status).toBe('pendiente');
      expect(new Date(result.body.createdAt).getTime()).toBeGreaterThanOrEqual(before-1000);
      expect(new Date(result.body.createdAt).getTime()).toBeLessThanOrEqual(Date.now()+1000);
      expect(result.body.deliveryDate).toBe(futureDate);
      expect(result.body.deliveryTime).toBe('14:30');
      expect(result.body.id).not.toBe('b0000000-0000-4000-8000-000000000000');
      const recovered = await request(app).get(`/orders/${result.body.id}`);
      expect(recovered.status).toBe(200);
      expect(recovered.body).toEqual(result.body);
      expect((await request(app).get('/orders')).body.items).toHaveLength(1);
    });

    it.each(['deliveryDate=2026-02-31','deliveryDate=','zoneId=invalido','deliveryDate=2026-10-20&deliveryDate=2026-10-26'])('rechaza filtro mal formado %s', async (query) => {
      const result = await request(app).get(`/orders?${query}`);
      expect(result.status).toBe(400);
      expect(result.body.code).toBe('VALIDATION_ERROR');
    });

    it('debe cumplir con los resultados esperados de la fixture: 12 sin filtro, 6 por fecha, 4 por zona, 2 por fecha+zona y 0 sin coincidencia', async () => {
      if (realDatabase) {
        loadRepresentativeFixture();
        const centro = await zoneRepository.findById('10000000-0000-4000-8000-000000000001');
        if (!centro) throw new Error('Falta Centro en la semilla original.');
        validZone = centro;
      } else {
        // 1. Crear las 3 zonas de la fixture: Centro (ya creada), Norte y Sur
        const zoneNorte = await zoneRepository.create(Zone.prepare({ name: 'Norte' }));
        const zoneSur = await zoneRepository.create(Zone.prepare({ name: 'Sur' }));

        const zones = [validZone, zoneNorte, zoneSur];
        const dates = ['2026-10-20', '2026-10-26'];

        // 2. Insertar 12 pedidos: 2 por cada combinación de zona y fecha
        for (const zone of zones) {
          for (const date of dates) {
            for (let i = 1; i <= 2; i++) {
              await request(app)
                .post('/orders')
                .send({
                  zoneId: zone.id,
                  deliveryAddress: `Dirección ${zone.name} ${date} #${i}`,
                  deliveryDate: date,
                  deliveryTime: `10:0${i}`,
                });
            }
          }
        }

      // Verificación 1: 12 sin filtros
      }
      const resTotal = await request(app).get('/orders');
      expect(resTotal.status).toBe(200);
      expect(resTotal.body.items).toHaveLength(12);

      // Verificación 2: 6 por fecha (2026-10-20)
      const resFecha = await request(app).get('/orders?deliveryDate=2026-10-20');
      expect(resFecha.status).toBe(200);
      expect(resFecha.body.items).toHaveLength(6);

      // Verificación 3: 4 por zona (Centro)
      const resZona = await request(app).get(`/orders?zoneId=${validZone.id}`);
      expect(resZona.status).toBe(200);
      expect(resZona.body.items).toHaveLength(4);

      // Verificación 4: 2 por fecha + zona (Centro AND 2026-10-20)
      const resFechaYZona = await request(app).get(
        `/orders?deliveryDate=2026-10-20&zoneId=${validZone.id}`
      );
      expect(resFechaYZona.status).toBe(200);
      expect(resFechaYZona.body.items).toHaveLength(2);
      expect(resFechaYZona.body.items.every((item: {zoneId:string;deliveryDate:string}) => item.zoneId===validZone.id && item.deliveryDate==='2026-10-20')).toBe(true);

      // Verificación 5: 0 sin coincidencias
      const resSinCoincidencia = await request(app).get('/orders?deliveryDate=2026-10-01');
      expect(resSinCoincidencia.status).toBe(200);
      expect(resSinCoincidencia.body.items).toHaveLength(0);
    });
  });
});
```

## GPIS-proyecto-final-ultima-milla-backend/test/unit/zone.test.ts

```typescript
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { Zone } from '../../src/modules/zones/domain/zone.entity.js';

const properties = {
  id: 'a0000000-0000-4000-8000-000000000001', name: ' Centro ',
  createdAt: new Date('2026-10-20T10:00:00.000Z'), updatedAt: new Date('2026-10-20T10:00:00.000Z'),
};

test('prepares only business data, leaving identity and timestamps to persistence', () => {
  assert.deepEqual(Zone.prepare({ name: ' Centro ' }), { name: 'Centro' });
  assert.throws(() => Zone.prepare({ name: ' ' }));
});
test('rehydration validates persisted dates', () => {
  assert.throws(() => Zone.create({ ...properties, createdAt: new Date('invalid') }));
  assert.throws(() => Zone.create({ ...properties, updatedAt: new Date('2026-10-19') }));
});
test('persisted dates cannot be mutated through inputs or getters', () => {
  const input = { ...properties, createdAt: new Date(properties.createdAt) };
  const zone = Zone.create(input);
  input.createdAt.setFullYear(2000);
  zone.updatedAt.setFullYear(2000);
  assert.equal(zone.toJSON().createdAt, '2026-10-20T10:00:00.000Z');
  assert.equal(zone.toJSON().updatedAt, '2026-10-20T10:00:00.000Z');
});
```

## GPIS-proyecto-final-ultima-milla-frontend/.github/workflows/ci.yml

```yaml
name: CI
on:
  pull_request:
  push:
    branches: [develop, master, main]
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
      - name: HTTP and DOM regressions
        run: npm test
```

## GPIS-proyecto-final-ultima-milla-frontend/cypress.config.mjs

```javascript
import { defineConfig } from 'cypress';
import process from 'node:process';

export default defineConfig({
  e2e: {
    baseUrl: 'http://127.0.0.1:5173',
    specPattern: 'cypress/e2e/**/*.cy.js',
    supportFile: false,
    env: { apiUrl: process.env.E2E_API_URL ?? 'http://127.0.0.1:3000' },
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
    const deliveryDate = '2099-10-20';
    const apiUrl = Cypress.env('apiUrl');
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
      cy.request(`${apiUrl}/orders/${response.body.id}`).its('body.deliveryAddress').should('eq', address);
    });
    cy.reload();
    cy.contains('button', 'Pedidos (HU-PED-01)').click();
    cy.get('table').contains(address).should('be.visible');
    cy.get('#filter-zone').select(zoneName);
    cy.get('#filter-date').type(deliveryDate);
    cy.contains('button', /^Filtrar$/).click();
    cy.get('table').contains(address).should('be.visible');
    cy.get('#filter-date').clear().type('2099-10-21');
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

## GPIS-proyecto-final-ultima-milla-frontend/eslint.config.js

```javascript
import js from '@eslint/js';
import tseslint from 'typescript-eslint';

export default tseslint.config(
  { ignores: ['dist/**', 'node_modules/**', 'coverage/**', 'cypress/screenshots/**', 'cypress/videos/**'] },
  js.configs.recommended,
  ...tseslint.configs.recommended,
  { files: ['test/**/*.mjs'], languageOptions: { globals: { document: 'readonly' } } },
  { files: ['cypress/**/*.js'], languageOptions: { globals: { cy: 'readonly', Cypress: 'readonly', describe: 'readonly', it: 'readonly', expect: 'readonly' } } },
  { rules: { '@typescript-eslint/no-unused-vars': ['error', { argsIgnorePattern: '^_', varsIgnorePattern: '^_' }] } },
);
```

## GPIS-proyecto-final-ultima-milla-frontend/sonar-project.properties

```javascript
sonar.projectKey=gpis-ultima-milla-web
sonar.projectName=GPIS Ultima Milla Web
sonar.sources=src
sonar.tests=test,cypress/e2e
sonar.sourceEncoding=UTF-8
sonar.exclusions=**/node_modules/**,**/dist/**,**/coverage/**
```

## GPIS-proyecto-final-ultima-milla-frontend/src/bootstrap/app.tsx

```tsx
import { useState } from 'react';
import { ZoneManagementView } from '../features/zones/index.js';
import { OrderManagementView } from '../features/orders/index.js';

import { FetchHttpClient } from '../shared/infrastructure/http/httpClient.js';
import { HttpZoneRepository } from '../features/zones/infrastructure/http/httpZoneRepository.js';
import { HttpOrderGateway } from '../features/orders/infrastructure/http/httpOrderGateway.js';

const httpClient = new FetchHttpClient();
const zoneRepository = new HttpZoneRepository(httpClient);
const orderGateway = new HttpOrderGateway(httpClient);

type ActiveTab = 'zones' | 'orders';

export function App() {
  const [activeTab, setActiveTab] = useState<ActiveTab>('zones');

  return (
    <main className="app-shell">
      <header className="app-hero">
        <p className="app-eyebrow">Gestión de Logística</p>
        <h1>Última Milla</h1>
        <p className="app-description">
          Panel de administración para la gestión de zonas de cobertura geográfica y asignación
          de pedidos de distribución.
        </p>
      </header>

      <nav className="app-nav" aria-label="Navegación principal del sistema">
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === 'zones'}
          className={`app-nav__tab ${activeTab === 'zones' ? 'app-nav__tab--active' : ''}`}
          onClick={() => setActiveTab('zones')}
        >
          Zonas de Entrega
        </button>
        <button
          type="button"
          role="tab"
          aria-selected={activeTab === 'orders'}
          className={`app-nav__tab ${activeTab === 'orders' ? 'app-nav__tab--active' : ''}`}
          onClick={() => setActiveTab('orders')}
        >
          Pedidos (HU-PED-01)
        </button>
      </nav>

      {activeTab === 'zones' && <ZoneManagementView repository={zoneRepository} />}
      {activeTab === 'orders' && <OrderManagementView orderGateway={orderGateway} zoneRepository={zoneRepository} />}
    </main>
  );
}
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/orders/application/getOrdersUseCase.ts

```typescript
import type { Order, OrderGateway, OrderFilters } from '../domain/index.js';

export class GetOrdersUseCase {
  constructor(private readonly orderGateway: OrderGateway) {}

  public execute(filters?: OrderFilters): Promise<Order[]> {
    return this.orderGateway.getAll(filters);
  }
}
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/orders/domain/order.ts

```typescript
export type OrderStatus = 'pendiente' | 'asignado_a_ruta' | 'recogido' | 'en_camino' | 'entregado';

export interface OrderFilters {
  zoneId?: string;
  deliveryDate?: string;
}

export interface Order {
  id: string;
  zoneId: string;
  deliveryAddress: string;
  deliveryDate: string;
  deliveryTime: string;
  status: OrderStatus;
  createdAt: string;
  updatedAt: string;
  zoneName?: string | undefined;
}

export interface CreateOrderInput {
  zoneId: string;
  deliveryAddress: string;
  deliveryDate: string;
  deliveryTime: string;
}

export interface OrderValidationErrors {
  zoneId?: string | undefined;
  deliveryAddress?: string | undefined;
  deliveryDate?: string | undefined;
  deliveryTime?: string | undefined;
}

export interface OrderValidationResult {
  isValid: boolean;
  errors: OrderValidationErrors;
}

/**
 * Reglas de negocio para Pedidos:
 * - zoneId: obligatorio y no vacío.
 * - deliveryAddress: obligatoria, no vacía tras trim, mínimo 5 caracteres.
 * - deliveryDate: formato YYYY-MM-DD y fecha válida.
 * - deliveryTime: formato HH:mm (00:00 - 23:59).
 * - Nota: El cliente web NO define 'status', 'id' ni 'createdAt' (responsabilidad del backend).
 */
export function validateOrder(input: CreateOrderInput): OrderValidationResult {
  const errors: OrderValidationErrors = {};

  const trimmedZoneId = input.zoneId ? input.zoneId.trim() : '';
  if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(trimmedZoneId)) {
    errors.zoneId = 'Debes seleccionar una zona de cobertura obligatoriamente.';
  }

  const trimmedAddress = input.deliveryAddress ? input.deliveryAddress.trim() : '';
  if (!trimmedAddress) {
    errors.deliveryAddress = 'La dirección de entrega no puede estar vacía.';

  }

  const datePattern = /^\d{4}-\d{2}-\d{2}$/;
  if (!input.deliveryDate || !datePattern.test(input.deliveryDate)) {
    errors.deliveryDate = 'La fecha de entrega debe tener un formato válido (AAAA-MM-DD).';
  } else {
    const parsedDate = new Date(`${input.deliveryDate}T00:00:00.000Z`);
    if (input.deliveryDate.startsWith('0000-') || !Number.isFinite(parsedDate.getTime()) || parsedDate.toISOString().slice(0, 10) !== input.deliveryDate) {
      errors.deliveryDate = 'La fecha ingresada no es una fecha válida en el calendario.';
    }
  }

  const timePattern = /^([01]\d|2[0-3]):[0-5]\d$/;
  if (!input.deliveryTime || !timePattern.test(input.deliveryTime)) {
    errors.deliveryTime = 'La hora de entrega debe tener un formato válido de 24 horas (HH:mm).';
  }

  const isValid = Object.keys(errors).length === 0;

  return {
    isValid,
    errors,
  };
}
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/orders/domain/orderGateway.ts

```typescript
import type { Order, CreateOrderInput, OrderFilters } from './order.js';

export interface OrderGateway {
  create(input: CreateOrderInput): Promise<Order>;
  getAll(filters?: OrderFilters): Promise<Order[]>;
}
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/orders/infrastructure/http/httpOrderGateway.ts

```typescript
import { defaultHttpClient, type HttpClient } from '../../../../shared/infrastructure/http/index.js';
import { hasMetadata, isRecord, isUuid, readItem, readItems } from '../../../../shared/infrastructure/http/response.js';
import { validateOrder, type Order, type CreateOrderInput, type OrderFilters, type OrderGateway } from '../../domain/index.js';

const statuses = ['pendiente', 'asignado_a_ruta', 'recogido', 'en_camino', 'entregado'];
function isOrder(value: unknown): value is Order {
  return isRecord(value) && hasMetadata(value) && isUuid(value.zoneId) &&
    typeof value.deliveryAddress === 'string' && typeof value.deliveryDate === 'string' &&
    typeof value.deliveryTime === 'string' && typeof value.status === 'string' && statuses.includes(value.status) &&
    validateOrder({ zoneId: value.zoneId, deliveryAddress: value.deliveryAddress, deliveryDate: value.deliveryDate, deliveryTime: value.deliveryTime }).isValid;
}

export class HttpOrderGateway implements OrderGateway {
  constructor(private readonly httpClient: HttpClient = defaultHttpClient) {}

  async create(input: CreateOrderInput): Promise<Order> {
    const { zoneId, deliveryAddress, deliveryDate, deliveryTime } = input;
    return readItem(await this.httpClient.post<unknown>('/orders', { zoneId, deliveryAddress, deliveryDate, deliveryTime }), isOrder);
  }

  async getAll(filters: OrderFilters = {}): Promise<Order[]> {
    const query = new URLSearchParams();
    if (filters.zoneId) query.set('zoneId', filters.zoneId);
    if (filters.deliveryDate) query.set('deliveryDate', filters.deliveryDate);
    const suffix = query.size ? `?${query}` : '';
    return readItems(await this.httpClient.get<unknown>(`/orders${suffix}`), isOrder);
  }
}

export const defaultOrderGateway = new HttpOrderGateway();
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/orders/presentation/components/OrderForm.tsx

```tsx
import { useState, type FormEvent, type FC } from 'react';
import type { Zone } from '../../../zones/domain/index.js';
import {
  validateOrder,
  type CreateOrderInput,
  type OrderValidationErrors,
} from '../../domain/index.js';
import { Button, TextInput, Select, Alert } from '../../../../shared/ui/index.js';

export interface OrderFormProps {
  zones: Zone[];
  isLoadingZones: boolean;
  onSubmit: (input: CreateOrderInput) => Promise<boolean>;
  isSubmitting?: boolean | undefined;
}

const initialFormState: CreateOrderInput = {
  zoneId: '',
  deliveryAddress: '',
  deliveryDate: '',
  deliveryTime: '',
};

export const OrderForm: FC<OrderFormProps> = ({
  zones,
  isLoadingZones,
  onSubmit,
  isSubmitting = false,
}) => {
  const [formData, setFormData] = useState<CreateOrderInput>(initialFormState);
  const [errors, setErrors] = useState<OrderValidationErrors>({});
  const [touched, setTouched] = useState<Partial<Record<keyof CreateOrderInput, boolean>>>({});

  const hasNoZones = !isLoadingZones && zones.length === 0;

  const validateField = (field: keyof CreateOrderInput, value: string) => {
    const updated = { ...formData, [field]: value };
    const validation = validateOrder(updated);
    setErrors((prev) => ({
      ...prev,
      [field]: validation.errors[field],
    }));
  };

  const handleChange = (field: keyof CreateOrderInput, value: string) => {
    setFormData((prev) => ({ ...prev, [field]: value }));
    if (touched[field]) {
      validateField(field, value);
    }
  };

  const handleBlur = (field: keyof CreateOrderInput) => {
    setTouched((prev) => ({ ...prev, [field]: true }));
    validateField(field, formData[field]);
  };

  const handleSubmit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();

    setTouched({
      zoneId: true,
      deliveryAddress: true,
      deliveryDate: true,
      deliveryTime: true,
    });

    const validation = validateOrder(formData);
    if (!validation.isValid) {
      setErrors(validation.errors);
      return;
    }

    setErrors({});
    const success = await onSubmit(formData);

    if (success) {
      setFormData(initialFormState);
      setTouched({});
    }
  };

  const zoneOptions = zones.map((z) => ({
    value: z.id,
    label: z.name,
  }));

  return (
    <form className="orders-form" onSubmit={handleSubmit} noValidate>
      {hasNoZones && (
        <Alert type="warning" title="Sin zonas registradas">
          Debes registrar al menos una zona de distribución en la pestaña &quot;Zonas de Entrega&quot;
          antes de poder generar pedidos.
        </Alert>
      )}

      <Select
        id="order-zone-select"
        label="Zona de Cobertura"
        placeholder={isLoadingZones ? 'Cargando zonas...' : 'Selecciona una zona...'}
        options={zoneOptions}
        value={formData.zoneId}
        onChange={(e) => handleChange('zoneId', e.target.value)}
        onBlur={() => handleBlur('zoneId')}
        error={touched.zoneId ? errors.zoneId : undefined}
        helperText="Selecciona la zona correspondiente a la ruta de entrega."
        isRequired
        disabled={isSubmitting || isLoadingZones || hasNoZones}
      />

      <TextInput
        id="order-address-input"
        label="Dirección de Entrega"
        placeholder="Ej. Calle 10 de Agosto N24-102 y Orellana"
        value={formData.deliveryAddress}
        onChange={(e) => handleChange('deliveryAddress', e.target.value)}
        onBlur={() => handleBlur('deliveryAddress')}
        error={touched.deliveryAddress ? errors.deliveryAddress : undefined}
        helperText="Ingresa la dirección detallada de destino."
        isRequired
        disabled={isSubmitting || hasNoZones}
        autoComplete="street-address"
      />

      <div className="orders-form__row">
        <TextInput
          id="order-date-input"
          type="date"
          label="Fecha de Entrega"
          value={formData.deliveryDate}
          onChange={(e) => handleChange('deliveryDate', e.target.value)}
          onBlur={() => handleBlur('deliveryDate')}
          error={touched.deliveryDate ? errors.deliveryDate : undefined}
          isRequired
          disabled={isSubmitting || hasNoZones}
        />

        <TextInput
          id="order-time-input"
          type="time"
          label="Hora de Entrega"
          value={formData.deliveryTime}
          onChange={(e) => handleChange('deliveryTime', e.target.value)}
          onBlur={() => handleBlur('deliveryTime')}
          error={touched.deliveryTime ? errors.deliveryTime : undefined}
          isRequired
          disabled={isSubmitting || hasNoZones}
        />
      </div>

      <div className="orders-form__actions">
        <Button
          type="submit"
          variant="primary"
          isLoading={isSubmitting}
          disabled={isSubmitting || hasNoZones}
        >
          {isSubmitting ? 'Registrando...' : 'Crear Pedido'}
        </Button>
      </div>
    </form>
  );
};
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/orders/presentation/components/OrderManagementView.tsx

```tsx
import { useState, type FC, type FormEvent } from 'react';
import type { OrderGateway, OrderFilters } from '../../domain/index.js';
import type { ZoneRepository } from '../../../zones/domain/index.js';
import { useOrders } from '../hooks/useOrders.js';
import { OrderForm } from './OrderForm.js';
import { OrderList } from './OrderList.js';
import { Alert, Button, Card } from '../../../../shared/ui/index.js';
import '../styles/orders.css';

export const OrderManagementView: FC<{ orderGateway: OrderGateway; zoneRepository: ZoneRepository }> = ({ orderGateway, zoneRepository }) => {
  const [draftFilters, setDraftFilters] = useState({ deliveryDate: '', zoneId: '' });
  const {
    orders,
    zones,
    isLoadingZones,
    isLoadingOrders,
    isSubmitting,
    error,
    ordersError,
    setFilters,
    successMessage,
    loadZones,
    loadOrders,
    createOrder,
    clearFeedback,
  } = useOrders(orderGateway, zoneRepository);

  const applyFilters = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    const selected: OrderFilters = {};
    if (draftFilters.deliveryDate) selected.deliveryDate = draftFilters.deliveryDate;
    if (draftFilters.zoneId) selected.zoneId = draftFilters.zoneId;
    setFilters(selected);
  };

  const handleRefresh = () => {
    void loadZones();
    void loadOrders();
  };

  const isRefreshing = isLoadingZones || isLoadingOrders;

  return (
    <section className="orders-layout" aria-labelledby="orders-view-title">
      <header className="orders-header">
        <div className="orders-header__title-group">
          <h2 id="orders-view-title">Gestión de Pedidos de Entrega (HU-PED-01)</h2>
          <p>Registra y programa nuevos pedidos de última milla asignándolos a sus zonas de cobertura.</p>
        </div>

        <Button
          type="button"
          variant="secondary"
          size="sm"
          isLoading={isRefreshing}
          onClick={handleRefresh}
          aria-label="Refrescar zonas y pedidos"
        >
          {isRefreshing ? 'Actualizando...' : '↻ Actualizar'}
        </Button>
      </header>

      {error && (
        <Alert type="error" title="Atención" onClose={clearFeedback}>
          {error}
        </Alert>
      )}

      {successMessage && (
        <Alert type="success" title="Pedido Registrado" onClose={clearFeedback}>
          {successMessage}
        </Alert>
      )}

      <div className="orders-grid">
        <Card variant="elevated" className="orders-form-card">
          <h3 className="orders-form-card__title">Programar Nuevo Pedido</h3>
          <OrderForm
            zones={zones}
            isLoadingZones={isLoadingZones}
            onSubmit={createOrder}
            isSubmitting={isSubmitting}
          />
        </Card>

        <Card variant="elevated" className="orders-list-card">
          <div className="orders-list-card__header">
            <h3 className="orders-list-card__title">Pedidos Programados</h3>
            <span className="orders-badge-count">
              {orders.length} {orders.length === 1 ? 'pedido' : 'pedidos'}
            </span>
          </div>

          <form onSubmit={applyFilters} aria-label="Filtrar pedidos">
            <label htmlFor="filter-date">Fecha de entrega</label>
            <input id="filter-date" type="date" value={draftFilters.deliveryDate}
              onChange={event => setDraftFilters(previous => ({ ...previous, deliveryDate: event.target.value }))} />
            <label htmlFor="filter-zone">Zona</label>
            <select id="filter-zone" value={draftFilters.zoneId}
              onChange={event => setDraftFilters(previous => ({ ...previous, zoneId: event.target.value }))}>
              <option value="">Todas las zonas</option>
              {zones.map(zone => <option key={zone.id} value={zone.id}>{zone.name}</option>)}
            </select>
            <Button type="submit" disabled={isLoadingOrders}>Filtrar</Button>
            <Button type="button" variant="secondary" onClick={() => {
              setDraftFilters({ deliveryDate: '', zoneId: '' }); setFilters({});
            }}>Limpiar filtros</Button>
          </form>
          {!ordersError && <OrderList orders={orders} isLoading={isLoadingOrders} />}
        </Card>
      </div>
    </section>
  );
};
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/orders/presentation/hooks/useOrders.ts

```typescript
import { useCallback, useMemo, useState } from 'react';
import type { ZoneRepository } from '../../../zones/domain/index.js';
import { GetZonesUseCase } from '../../../zones/application/index.js';
import type { OrderGateway, CreateOrderInput, OrderFilters } from '../../domain/index.js';
import { CreateOrderUseCase, GetOrdersUseCase } from '../../application/index.js';
import { useAsyncList } from '../../../../shared/ui/hooks/useAsyncList.js';

export function useOrders(orderGateway: OrderGateway, zoneRepository: ZoneRepository) {
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [writeError, setWriteError] = useState<string | null>(null);
  const [successMessage, setSuccessMessage] = useState<string | null>(null);
  const [filters, setFilters] = useState<OrderFilters>({});
  const getZones = useMemo(() => new GetZonesUseCase(zoneRepository), [zoneRepository]);
  const registerOrder = useMemo(() => new CreateOrderUseCase(orderGateway), [orderGateway]);
  const getOrders = useMemo(() => new GetOrdersUseCase(orderGateway), [orderGateway]);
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
    } catch (failure) {
      setWriteError(failure instanceof Error ? failure.message : 'Error al registrar el pedido');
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

## GPIS-proyecto-final-ultima-milla-frontend/src/features/zones/domain/zone.ts

```typescript
export interface Zone {
  id: string;
  name: string;
  createdAt: string;
  updatedAt: string;
}

export interface CreateZoneInput {
  name: string;
}

export interface ZoneValidationResult {
  isValid: boolean;
  error?: string;
}

/**
 * Regla de negocio para Zonas:
 * Una zona válida requiere un nombre no vacío (rechazar espacios vacíos o cadenas vacías).
 */
export function validateZoneName(name: string): ZoneValidationResult {
  if (typeof name !== 'string') {
    return {
      isValid: false,
      error: 'El nombre de la zona debe ser un texto.',
    };
  }

  const trimmed = name.trim();

  if (trimmed.length === 0) {
    return {
      isValid: false,
      error: 'El nombre de la zona no puede estar vacío ni contener solo espacios.',
    };
  }

  return { isValid: true };
}
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/zones/infrastructure/http/httpZoneRepository.ts

```typescript
import { defaultHttpClient, type HttpClient } from '../../../../shared/infrastructure/http/index.js';
import { hasMetadata, isRecord, readItem, readItems } from '../../../../shared/infrastructure/http/response.js';
import type { Zone, CreateZoneInput, ZoneRepository } from '../../domain/index.js';

function isZone(value: unknown): value is Zone {
  return isRecord(value) && hasMetadata(value) && typeof value.name === 'string' && value.name.trim().length > 0;
}

export class HttpZoneRepository implements ZoneRepository {
  constructor(private readonly httpClient: HttpClient = defaultHttpClient) {}

  async getAll(): Promise<Zone[]> {
    return readItems(await this.httpClient.get<unknown>('/zones'), isZone);
  }

  async create(input: CreateZoneInput): Promise<Zone> {
    return readItem(await this.httpClient.post<unknown>('/zones', { name: input.name }), isZone);
  }
}

export const defaultZoneRepository = new HttpZoneRepository();
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/zones/presentation/components/ZoneForm.tsx

```tsx
import { useState, type FormEvent, type FC } from 'react';
import { validateZoneName } from '../../domain/index.js';
import { Button, TextInput } from '../../../../shared/ui/index.js';

export interface ZoneFormProps {
  onSubmit: (name: string) => Promise<boolean>;
  isSubmitting?: boolean | undefined;
}

export const ZoneForm: FC<ZoneFormProps> = ({ onSubmit, isSubmitting = false }) => {
  const [name, setName] = useState('');
  const [validationError, setValidationError] = useState<string | undefined>(undefined);
  const [touched, setTouched] = useState(false);

  const handleNameChange = (value: string) => {
    setName(value);
    if (touched) {
      const validation = validateZoneName(value);
      setValidationError(validation.isValid ? undefined : validation.error);
    }
  };

  const handleSubmit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setTouched(true);

    const validation = validateZoneName(name);
    if (!validation.isValid) {
      setValidationError(validation.error);
      return;
    }

    setValidationError(undefined);
    const success = await onSubmit(name);

    if (success) {
      setName('');
      setTouched(false);
    }
  };

  return (
    <form className="zones-form" onSubmit={handleSubmit} noValidate>
      <TextInput
        id="zone-name-input"
        label="Nombre de la Zona"
        placeholder="Ej. Centro, Norte, Sur"
        value={name}
        onChange={(e) => handleNameChange(e.target.value)}
        onBlur={() => {
          setTouched(true);
          const validation = validateZoneName(name);
          setValidationError(validation.isValid ? undefined : validation.error);
        }}
        error={validationError}
        helperText="Ingresa un nombre representativo para el área de distribución."
        isRequired
        disabled={isSubmitting}
        autoComplete="off"
      />

      <div className="zones-form__actions">
        <Button
          type="submit"
          variant="primary"
          isLoading={isSubmitting}
          disabled={isSubmitting}
        >
          {isSubmitting ? 'Guardando...' : 'Crear Zona'}
        </Button>
      </div>
    </form>
  );
};
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/zones/presentation/components/ZoneManagementView.tsx

```tsx
import type { FC } from 'react';
import type { ZoneRepository } from '../../domain/index.js';
import { useZones } from '../hooks/useZones.js';
import { ZoneForm } from './ZoneForm.js';
import { ZoneList } from './ZoneList.js';
import { Alert, Button, Card } from '../../../../shared/ui/index.js';
import '../styles/zones.css';

export const ZoneManagementView: FC<{ repository: ZoneRepository }> = ({ repository }) => {
  const {
    zones,
    isLoading,
    isCreating,
    error,
    loadError,
    successMessage,
    loadZones,
    createZone,
    clearFeedback,
  } = useZones(repository);

  return (
    <section className="zones-layout" aria-labelledby="zones-view-title">
      <header className="zones-header">
        <div className="zones-header__title-group">
          <h2 id="zones-view-title">Gestión de Zonas de Distribución</h2>
          <p>Define y consulta las áreas geográficas operativas para la última milla.</p>
        </div>

        <Button
          type="button"
          variant="secondary"
          size="sm"
          isLoading={isLoading}
          onClick={() => void loadZones()}
          aria-label="Refrescar lista de zonas"
        >
          {isLoading ? 'Actualizando...' : '↻ Actualizar'}
        </Button>
      </header>

      {error && (
        <Alert type="error" title="Atención" onClose={clearFeedback}>
          {error}
        </Alert>
      )}

      {successMessage && (
        <Alert type="success" title="Operación Exitosa" onClose={clearFeedback}>
          {successMessage}
        </Alert>
      )}

      <div className="zones-grid">
        <Card variant="elevated" className="zones-form-card">
          <h3 className="zones-form-card__title">Registrar Nueva Zona</h3>
          <ZoneForm onSubmit={createZone} isSubmitting={isCreating} />
        </Card>

        <Card variant="elevated" className="zones-list-card">
          <div className="zones-list-card__header">
            <h3 className="zones-list-card__title">Zonas Operativas</h3>
            <span className="zones-badge-count">
              {zones.length} {zones.length === 1 ? 'zona' : 'zonas'}
            </span>
          </div>

          {!loadError && <ZoneList zones={zones} isLoading={isLoading} />}
        </Card>
      </div>
    </section>
  );
};
```

## GPIS-proyecto-final-ultima-milla-frontend/src/features/zones/presentation/hooks/useZones.ts

```typescript
import { useCallback, useMemo, useState } from 'react';
import type { ZoneRepository } from '../../domain/index.js';
import { GetZonesUseCase, CreateZoneUseCase } from '../../application/index.js';
import { useAsyncList } from '../../../../shared/ui/hooks/useAsyncList.js';

export function useZones(repository: ZoneRepository) {
  const [isCreating, setIsCreating] = useState(false);
  const [writeError, setWriteError] = useState<string | null>(null);
  const [successMessage, setSuccessMessage] = useState<string | null>(null);
  const getZones = useMemo(() => new GetZonesUseCase(repository), [repository]);
  const registerZone = useMemo(() => new CreateZoneUseCase(repository), [repository]);
  const load = useCallback(() => getZones.execute(), [getZones]);
  const { items: zones, isLoading, error: loadError, refresh: loadZones, updateItems, clearError } = useAsyncList(load);

  const createZone = useCallback(async (name: string): Promise<boolean> => {
    setIsCreating(true);
    setWriteError(null);
    setSuccessMessage(null);
    try {
      const newZone = await registerZone.execute({ name });
      updateItems(previous => [newZone, ...previous.filter(zone => zone.id !== newZone.id)]);
      setSuccessMessage(`Zona "${newZone.name}" creada exitosamente.`);
      return true;
    } catch (failure) {
      setWriteError(failure instanceof Error ? failure.message : 'Error al crear la zona');
      return false;
    } finally { setIsCreating(false); }
  }, [registerZone, updateItems]);

  const clearFeedback = useCallback(() => {
    setWriteError(null);
    setSuccessMessage(null);
    clearError();
  }, [clearError]);

  return { zones, isLoading, isCreating, error: writeError ?? loadError, loadError, successMessage, loadZones, createZone, clearFeedback };
}
```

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

  private async request<T>(endpoint: string, init: RequestOptions = {}): Promise<T> {
    const url = this.buildUrl(endpoint);

    const headers: Record<string, string> = {
      Accept: 'application/json',
      ...(init.headers ?? {}),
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

    let response: Response;
    try {
      response = await fetch(url, fetchConfig);
    } catch (networkError) {
      if (networkError instanceof Error && networkError.name === 'TimeoutError') {
        const uncertainWrite = init.method !== 'GET';
        const message = uncertainWrite
          ? 'No se recibió confirmación del servidor. Consulta el listado antes de volver a registrar la operación.'
          : 'El servidor superó el tiempo de espera. Intenta consultar nuevamente.';
        throw new HttpError(0, 'TimeoutError', { message });
      }
      const message = networkError instanceof Error ? networkError.message : 'Error de red';
      throw new HttpError(0, 'NetworkError', { message: `No se pudo conectar con el servidor: ${message}` });
    }

    if (!response.ok) {
      const errorBody = await response.text();
      let errorDetails: unknown = errorBody;
      try {
        errorDetails = JSON.parse(errorBody);
      } catch {
        // Preserve text/HTML proxy errors without reading the body twice.
      }

      throw new HttpError(response.status, response.statusText, errorDetails);
    }

    if (response.status === 204) {
      return undefined as unknown as T;
    }

    const contentType = response.headers.get('content-type');
    if (contentType && contentType.includes('application/json')) {
      return (await response.json()) as T;
    }

    return (await response.text()) as unknown as T;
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

## GPIS-proyecto-final-ultima-milla-frontend/src/shared/infrastructure/http/response.ts

```typescript
export function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

export function isUuid(value: unknown): value is string {
  return typeof value === 'string' && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value);
}

export function hasMetadata(value: Record<string, unknown>): boolean {
  return isUuid(value.id) && [value.createdAt, value.updatedAt].every(
    date => typeof date === 'string' && /^\d{4}-\d\d-\d\dT/.test(date) && date.endsWith('Z') && Number.isFinite(Date.parse(date)),
  );
}

export function readItem<T>(value: unknown, isItem: (item: unknown) => item is T): T {
  if (!isItem(value)) throw new Error('La respuesta del servidor no cumple el contrato de la API.');
  return value;
}

export function readItems<T>(value: unknown, isItem: (item: unknown) => item is T): T[] {
  if (!isRecord(value) || !Array.isArray(value.items) || !value.items.every(isItem)) {
    throw new Error('La respuesta del servidor no cumple el contrato de la API.');
  }
  return value.items;
}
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
    } catch (failure) {
      if (mounted.current && request === version.current) {
        setError(failure instanceof Error ? failure.message : 'No se pudo recuperar el listado.');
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

## GPIS-proyecto-final-ultima-milla-frontend/test/hooks.test.mjs

```javascript
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { JSDOM } from 'jsdom';
import { createServer } from 'vite';
import { act, createElement } from 'react';

let vite;
let dom;
let createRoot;
let useZones;
let useOrders;
let OrderManagementView;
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
  vite = await createServer({ server: { middlewareMode: true }, appType: 'custom' });
  ({ useZones } = await vite.ssrLoadModule('/src/features/zones/presentation/hooks/useZones.ts'));
  ({ useOrders } = await vite.ssrLoadModule('/src/features/orders/presentation/hooks/useOrders.ts'));
  ({ OrderManagementView } = await vite.ssrLoadModule('/src/features/orders/presentation/components/OrderManagementView.tsx'));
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
  vite = await createServer({ server: { middlewareMode: true }, appType: 'custom' });
  server = createHttpServer(async (request, response) => {
    let body = '';
    for await (const chunk of request) body += chunk;
    received = { url: request.url, method: request.method, contentType: request.headers['content-type'], body: body ? JSON.parse(body) : undefined };
    const current = reply;
    if (current.delay) await delay(current.delay);
    response.writeHead(current.status ?? 200, { 'Content-Type': current.type ?? 'application/json' });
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
  vite = await createServer({ server: { middlewareMode: true }, appType: 'custom' });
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

