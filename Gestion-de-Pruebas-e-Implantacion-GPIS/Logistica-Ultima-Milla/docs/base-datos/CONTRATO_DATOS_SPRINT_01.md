# Contrato de consumo de datos · Sprint 1

**Repositorios:** backend y frontend son independientes, con configuración, lockfile y CI propios. Persistencia y API pertenecen a backend; frontend consume HTTP y una revisión del contrato, sin imports entre clones.

Especificación de transporte y consumo. La base física completa y su operación se definen exclusivamente en el manual de base de datos.

## 1. Campos consumidos por el Sprint

| Tabla / campo | Tipo PostgreSQL | Nulo | Regla / origen |
|---|---|---|---|
| zones.id | uuid | No | PK; generado en persistencia por gen_random_uuid() |
| zones.name | text | No | Al menos un carácter no blanco; no se exige unicidad de nombre |
| zones.created_at | timestamptz | No | Reloj confiable de servidor; default DB de respaldo |
| zones.updated_at | timestamptz | No | Persistencia al crear/cambiar mediante defaults/triggers |
| orders.id | uuid | No | PK; generado en persistencia |
| orders.zone_id | uuid | No | FK zones.id, ON DELETE RESTRICT |
| orders.delivery_address | text | No | Al menos un carácter no blanco |
| orders.delivery_date | date | No | Día deseado de entrega; no derivar de created_at |
| orders.delivery_time | time(0) without time zone | No | HH:mm; 00:00 a 23:59; segundos 0; DB excluye 24:00 |
| orders.status | text | No | Estado inicial pendiente; la base completa admite el ciclo de estados posterior; no aceptar del cliente al registrar |
| orders.created_at | timestamptz | No | Fecha de registro del servidor; no aceptar del cliente |
| orders.updated_at | timestamptz | No | Servidor al crear/cambiar; default no actualiza solo |

El consumo mínimo S1 expone **12 campos de dos tablas**; la base física completa contiene 10 tablas y 94 columnas, además de schema_migrations. No reducir el esquema al consumo de esta semana. Índices: PK de ambas; `orders(zone_id, delivery_date, id)` y `orders(delivery_date, id)`. La primera estructura cubre FK por prefijo. Convención de listado: ID ascendente para resultado determinista.

## 2. DTO y formatos que usa Alexis

En DB se usa snake_case y en JSON camelCase con mapeo único en API. UUID siempre es string en clientes y fixtures. Los siguientes ejemplos no fijan URLs; Cristian documenta las operaciones de alta/listado/consulta en S1-T06.

Crear zona:

```json
{ "name": "Centro" }
```

Respuesta de zona, ejemplo de fixture:

```json
{
  "id": "10000000-0000-4000-8000-000000000001",
  "name": "Centro",
  "createdAt": "2026-10-19T14:00:00.000Z",
  "updatedAt": "2026-10-19T14:00:00.000Z"
}
```

Crear pedido:

```json
{
  "zoneId": "10000000-0000-4000-8000-000000000001",
  "deliveryAddress": "Calle Prueba 123",
  "deliveryDate": "2026-10-20",
  "deliveryTime": "10:00"
}
```

Respuesta de pedido, ejemplo de fixture:

```json
{
  "id": "20000000-0000-4000-8000-000000000001",
  "zoneId": "10000000-0000-4000-8000-000000000001",
  "deliveryAddress": "Calle Prueba 123",
  "deliveryDate": "2026-10-20",
  "deliveryTime": "10:00",
  "status": "pendiente",
  "createdAt": "2026-10-19T14:00:00.000Z",
  "updatedAt": "2026-10-19T14:00:00.000Z"
}
```

JSON de consulta de listado: `{ "items": [] }`, con elementos de la forma anterior; una consulta válida sin resultados no es error. Filtros opcionales `deliveryDate` y `zoneId`; juntos usan AND. ID con formato inválido produce validación, no consulta vacía; ID de zona bien formado pero sin coincidencias devuelve vacío para el listado. Para crear un pedido, un ID bien formado pero inexistente se rechaza.

Los ejemplos están fijados para tests, no se reutilizan como IDs obligatorios en producción. No añadir zoneName persistido en orders: resolver el nombre mediante catálogo de zonas; una futura proyección puede incluirlo explícitamente.

## 3. Fechas sin desplazamientos

- `deliveryDate`: string YYYY-MM-DD, día local del negocio. `deliveryTime`: string HH:mm sin sufijo Z. No transformar estos valores a UTC y luego recortar la fecha.
- `createdAt`/`updatedAt`: instante ISO-8601 en UTC, mostrando fecha local solo al presentar. Ejemplo: 19/10/2026 09:00 Ecuador equivale a 2026-10-19T14:00:00Z.
- Si Prisma representa `date` o `time` mediante objetos Date, el adaptador de persistencia debe mapearlos sin conversión accidental al día anterior en Ecuador. Probar ida/vuelta y límites cercanos a medianoche; no exponer directamente la serialización de un objeto de fecha arbitrario para `deliveryTime`.
- La fecha de entrega puede coincidir con hoy o ser futura. El rechazo de días pasados es propuesta que confirma PO; no afirmar que una hora aproximada anterior de hoy está prohibida hasta definir esa regla.
- El reloj de negocio se obtiene por un puerto; la integración usa los instantes reales de servidor y persistencia. El cliente no impone auditoría.

## 4. Validación y errores compartidos

| Situación | Código de aplicación propuesto | Comportamiento |
|---|---|---|
| Falta campo o fecha/hora/UUID mal formado | VALIDATION_ERROR | Identificar campo; sin escritura |
| Alta de pedido con zona inexistente | ZONE_NOT_FOUND | Rechazar, incluso si la UI tuvo un selector válido antes |
| FK/estado colisiona con otra operación | DATA_CONFLICT | Error controlado, reconsulta si procede |
| Fallo de persistencia/servicio | PERSISTENCE_UNAVAILABLE | No confirmar éxito; no exponer SQL/credenciales; conservar datos del formulario |

Son códigos propuestos del contrato S1; la API documenta su formato HTTP en S1-T06. Los nombres de campos que se señalan al cliente son los de JSON, no columnas SQL. No confiar solo en validación web: pruebas deben enviar requests inválidas directamente a la API.

El servicio recibe un DTO permitido y construye la escritura; no hace asignación masiva de campos del cliente a la entidad. Una única inserción de pedido no requiere inventar múltiples tablas para demostrar transacciones; el esquema SQL completo preparado ya registra eventos dentro de la misma transacción.

## 5. Fixture común y controles esperados

Matías genera zonas Centro/Norte/Sur con UUID fijos y doce pedidos. Distribución: dos pedidos por cada combinación de 3 zonas y 2 fechas (20 y 26/10/2026). Creación controlada al 19/10/2026 09:00 Ecuador. Contactos, si se añaden, son ficticios.

| Consulta | Resultado esperado sobre fixture intacta |
|---|---:|
| Sin filtros | 12 |
| Fecha 20/10 o 26/10 | 6 |
| Una zona | 4 |
| Fecha + zona | 2 |
| Fecha válida sin pedidos | 0 |

Los tests que agregan zonas/pedidos restauran/aislan su propia fixture; no validar estos conteos sobre una base compartida que otras pruebas modifican. Guardar hash/versión de seed y commit en reportes. Aún no es una campaña de volumen.

## 6. Responsabilidades e integración

- **Cristian:** S1-T06/T12/T13/T17: mapeo físico/JSON de pedido, reloj confiable, consultas y FK; revisa la política de zona y propuestas SQL en S1-T11.
- **Jhon:** S1-T07/T08/T16/T20/T21: zona, reglas/errores y suite API/DB con esta fixture; incorpora pruebas de relación, fechas y filtros.
- **Alexis:** S1-T09/T14/T18 y componentes: selector maneja IDs; fecha/hora conservan formato local; UI usa respuestas/errores del contrato; sin acceso DB.
- **Matías:** S1-T02/T03/T22/T24/T25: aplica la misma cadena de migraciones, prepara DB por job y seed, ejecuta pruebas reales y reúne evidencia.

Cada cambio del contrato debe reflejarse en API, UI y pruebas en el mismo PR o en cambios compatibles coordinados. Estas reglas se incluyen en las guías individuales; no agregan horas al pronóstico de 15 h por integrante.

## 7. Aceptación antes de implementar

Motor/ORM ya confirmados: PostgreSQL/Prisma. En Planning se fijan versiones y se revisan selección manual de zona, campos mínimos y política de fechas pasadas contra el comportamiento SQL preparado. Los tipos, DTO e índices propuestos permiten preparar el trabajo mientras se revisan esas decisiones. Implementar después migraciones y tests contra PostgreSQL real. Este contrato no afirma que ya existan tablas, endpoints ni resultados aprobados.
