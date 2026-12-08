import { randomBytes, scryptSync } from 'node:crypto';
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const KEY_LENGTH = 64;
const SALT_BYTES = 16;

function hashPassword(password) {
  const saltHex = randomBytes(SALT_BYTES).toString('hex');
  const derived = scryptSync(password, saltHex, KEY_LENGTH);
  return `scrypt$${saltHex}$${derived.toString('hex')}`;
}

const users = [
  {
    id: '30000000-0000-4000-8000-000000000001',
    email: 'admin@logistica.local',
    password: 'Admin1234!',
    role: 'personal',
    displayName: 'Admin / Personal',
  },
  {
    id: '30000000-0000-4000-8000-000000000002',
    email: 'repartidor1@logistica.local',
    password: 'Repartidor1234!',
    role: 'repartidor',
    displayName: 'Repartidor Demo 1',
  },
  {
    id: '30000000-0000-4000-8000-000000000003',
    email: 'repartidor2@logistica.local',
    password: 'Repartidor1234!',
    role: 'repartidor',
    displayName: 'Repartidor Demo 2',
  },
  {
    id: '30000000-0000-4000-8000-000000000004',
    email: 'cliente@logistica.local',
    password: 'Cliente1234!',
    role: 'cliente',
    displayName: 'Cliente Demo',
  },
];

const values = users
  .map(
    (user) =>
      `  ('${user.id}', '${user.email}', '${user.email}', '${hashPassword(user.password)}', '${user.role}', '${user.displayName}', true)`,
  )
  .join(',\n');

const sql = `\\set ON_ERROR_STOP on
SET search_path = logistica, pg_catalog;

-- 1) Cuatro cuentas de prueba con hash Scrypt compatible con ScryptPasswordHasher.
INSERT INTO app_users(id, auth_subject, email, password_hash, role, display_name, is_active)
VALUES
${values}
ON CONFLICT (id) DO UPDATE SET
  auth_subject = EXCLUDED.auth_subject,
  email = EXCLUDED.email,
  password_hash = EXCLUDED.password_hash,
  role = EXCLUDED.role,
  display_name = EXCLUDED.display_name,
  is_active = EXCLUDED.is_active;

-- 2) Vincular cada cuenta de repartidor con su courier (RBAC de /couriers/:id/availability y /couriers/:id/route).
UPDATE couriers
SET user_id = '30000000-0000-4000-8000-000000000002'
WHERE id = '40000000-0000-4000-8000-000000000001'
  AND user_id IS DISTINCT FROM '30000000-0000-4000-8000-000000000002';

UPDATE couriers
SET user_id = '30000000-0000-4000-8000-000000000003'
WHERE id = '40000000-0000-4000-8000-000000000002'
  AND user_id IS DISTINCT FROM '30000000-0000-4000-8000-000000000003';

-- 3) Los pedidos demo pendientes pasan a la fecha vigente local para poder planificar rutas hoy.
UPDATE orders
SET delivery_date = (clock_timestamp() AT TIME ZONE 'America/Guayaquil')::date
WHERE status = 'pendiente'
  AND delivery_date < (clock_timestamp() AT TIME ZONE 'America/Guayaquil')::date
  AND id IN (
    SELECT id FROM orders WHERE status = 'pendiente' ORDER BY id LIMIT 12
  );

SELECT u.email, u.role, u.display_name, c.id AS courier_id
FROM app_users u
LEFT JOIN couriers c ON c.user_id = u.id
ORDER BY u.email;

SELECT status, delivery_date, count(*) AS pedidos
FROM orders
GROUP BY status, delivery_date
ORDER BY delivery_date, status;
`;

const here = dirname(fileURLToPath(import.meta.url));
const target = join(here, 'seed-users.sql');
writeFileSync(target, sql, 'utf8');
process.stdout.write(`SQL generado en ${target}\n`);
