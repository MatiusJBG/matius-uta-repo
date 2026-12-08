# Backend — API de Productos (Flask + SQL Server)

Documentación técnica completa sobre la arquitectura, estructura de clases, capa de acceso a datos (DAL), capa de servicios con validaciones de negocio, controladores HTTP y flujo de ejecución del backend.

---

## 1. Arquitectura del Sistema

El backend está construido bajo una **Arquitectura en Capas (Layered Architecture)** aplicando principios de **Programación Orientada a Objetos (POO)** e **Inversión de Dependencias (Dependency Injection por constructor)**.

Cada capa tiene una responsabilidad única y bien delimitada, comunicándose únicamente con su capa inmediatamente inferior:

```
                  ┌──────────────────────────────────────────┐
                  │             Cliente HTTP                 │
                  │   (Frontend Flutter, Postman, Browser)   │
                  └────────────────────┬─────────────────────┘
                                       │ Peticiones HTTP (JSON)
                                       ▼
┌────────────────────────────────────────────────────────────────────────────┐
│ Capa de Presentación / Controladores (controllers/)                        │
│ - product_controller.py: Blueprints de Flask (/api/products)               │
│ - Maneja serialización/deserialización JSON y códigos de estado HTTP.      │
└──────────────────────────────────────┬─────────────────────────────────────┘
                                       │ Llama a métodos de servicio
                                       ▼
┌────────────────────────────────────────────────────────────────────────────┐
│ Capa de Lógica de Negocio / Servicios (services/)                          │
│ - product_service.py: Clase ProductService                                 │
│ - Valida reglas de negocio, tipos, rangos y sanitización de datos.         │
└──────────────────────────────────────┬─────────────────────────────────────┘
                                       │ Invoca operaciones DAL
                                       ▼
┌────────────────────────────────────────────────────────────────────────────┐
│ Capa de Acceso a Datos / DAL (dal/)                                        │
│ - product_dal.py: ProductDAL (ejecución de SQL y mapeo a entidades)        │
│ - database.py: Database (gestión de conexiones ODBC con pyodbc)            │
└──────────────────────────────────────┬─────────────────────────────────────┘
                                       │ Consultas SQL / Stored Procedures
                                       ▼
┌────────────────────────────────────────────────────────────────────────────┐
│ Base de Datos (SQL Server)                                                 │
│ - Vista: products_vw                                                       │
│ - Procedimiento Almacenado: products_insert_sp                             │
└────────────────────────────────────────────────────────────────────────────┘
```

### Componentes Transversales
- **Modelos (`models/product.py`)**: Entidades de dominio fuertemente tipadas que viajan entre capas (`Product`).
- **Configuración (`config.py`)**: Parámetros globales de red, servidor y cadena de conexión ODBC.
- **Excepciones (`exceptions.py`)**: Jerarquía tipada de errores (`AppException`, `ValidationError`, `NotFoundError`, `DatabaseConnectionError`, etc.) con códigos HTTP mapeados.

---

## 2. Estructura de Directorios y Archivos

```
backend/
├── app.py                      # Punto de entrada y fábrica de la aplicación Flask (create_app)
├── config.py                   # Configuración del servidor y cadena de conexión ODBC
├── exceptions.py               # Jerarquía de excepciones personalizadas de la aplicación
├── requirements.txt           # Dependencias de Python (Flask, Flask-CORS, pyodbc)
├── models/
│   └── product.py              # Modelo de datos / Entidad de dominio (Product)
├── dal/
│   ├── database.py             # Gestión de la conexión ODBC (Database)
│   └── product_dal.py          # Data Access Layer para productos (ProductDAL)
├── services/
│   └── product_service.py      # Lógica de negocio y validaciones (ProductService)
└── controllers/
    └── product_controller.py   # Controlador HTTP / Blueprint de productos (/api/products)
```

---

## 3. Análisis Detallado de Clases y Módulos

### 3.1. `models/product.py` — Entidad `Product`
Implementada como una `@dataclass` de Python, encapsula las propiedades de un producto en el sistema:

- **Atributos**:
  - `id` (`Optional[int]`): Identificador único del producto en la base de datos.
  - `name` (`Optional[str]`): Nombre descriptivo del producto.
  - `price` (`Optional[float]`): Precio unitario del producto.
  - `stock` (`Optional[int]`): Cantidad disponible en inventario.
- **Métodos**:
  - `to_dict() -> dict`: Convierte el objeto a un diccionario serializable a formato JSON, realizando conversiones seguras de tipos.

### 3.2. `dal/database.py` — Conexión `Database`
Encapsula la interacción directa con el driver ODBC mediante `pyodbc`:

- **`__init__(connection_string: str)`**: Almacena la cadena de conexión configurada.
- **`get_connection() -> pyodbc.Connection`**: Crea y retorna una nueva conexión abierta hacia el servidor SQL Server.

### 3.3. `dal/product_dal.py` — Acceso a Datos `ProductDAL`
Capa encargada de ejecutar las sentencias SQL y traducir los resultados relacionales a objetos del dominio:

- **`_handle_pyodbc_error(e: Exception)`**: Atrapa errores nativos de `pyodbc` y los traduce a excepciones semánticas:
  - `pyodbc.OperationalError` $\rightarrow$ `DatabaseConnectionError` (HTTP 503).
  - `pyodbc.IntegrityError` $\rightarrow$ `DatabaseConflictError` (HTTP 409).
  - `pyodbc.DataError` $\rightarrow$ `DatabaseDataError` (HTTP 422).
  - `pyodbc.Error` $\rightarrow$ `DatabaseInternalError` (HTTP 500).
- **`get_all() -> list[Product]`**:
  - Consulta la vista `products_vw`:
    ```sql
    select ID as id, NOMBRE as name, PRECIO as price, STOCK as stock from products_vw
    ```
  - Mapea las filas resultantes a instancias de la clase `Product`.
  - Garantiza el cierre de conexión dentro de un bloque `try...finally`.
- **`get_by_id(product_id: int) -> Optional[Product]`**:
  - Consulta parametrizada sobre `products_vw where ID = ?`.
  - Retorna la entidad `Product` si existe, o `None` en caso contrario.
- **`create(name: str, price: float, stock: int) -> None`**:
  - Ejecuta el stored procedure:
    ```sql
    Exec products_insert_sp ?, ?, ?
    ```
  - Invoca `conn.commit()` para asegurar la persistencia transaccional.

### 3.4. `services/product_service.py` — Lógica de Negocio `ProductService`
Aísla las reglas de validación y la orquestación del acceso a datos:

- **`list_products() -> list[Product]`**: Solicita el listado a la DAL.
- **`get_product(product_id: int) -> Optional[Product]`**: Valida que el identificador sea un entero positivo y consulta la DAL.
- **`validate_product_data(name, price, stock) -> tuple[str, float, int]`**:
  Aplica validaciones estrictas antes de persistir datos:
  1. **Nombre (`name`)**:
     - Obligatorio, de tipo texto, sin espacios vacíos.
     - Longitud máxima de 50 caracteres.
     - Sin puntos (`.`), sin comas consecutivas (`,,`), no puede iniciar ni terminar en coma.
     - Solo permite caracteres alfanuméricos (`a-zA-Z0-9`), letras acentuadas (`áéíóúÁÉÍÓÚñÑüÜ`), espacios y comas simples mediante expresión regular (`_NAME_ALLOWED_CHARS_REGEX`).
  2. **Precio (`price`)**:
     - Obligatorio, numérico (convertible a `float`), mayor estricto a 0 (`> 0`).
     - Longitud máxima de representación de 20 caracteres.
  3. **Stock (`stock`)**:
     - Obligatorio, numérico entero (convertible a `int`), mayor o igual a 0 (`>= 0`).
     - Longitud máxima de representación de 10 caracteres.
- **`create_product(name, price, stock) -> None`**: Ejecuta las validaciones y, si son exitosas, invoca `ProductDAL.create`.

### 3.5. `controllers/product_controller.py` — Rutas HTTP `products_bp`
Blueprint de Flask bajo el prefijo `/api/products`:

- **Composición e Inyección de Dependencias**:
  ```python
  _database = Database(Config.connection_string())
  _product_dal = ProductDAL(_database)
  _product_service = ProductService(_product_dal)
  ```
- **Manejo Centralizado de Excepciones**: Cada endpoint captura tanto `AppException` (respondiendo con su `status_code` y mensaje correspondiente) como `Exception` generales (respondiendo con HTTP 500).

### 3.6. `config.py` — Configuración `Config`
Centraliza los parámetros del entorno:
- `DRIVER`: Driver ODBC (`{ODBC Driver 17 for SQL Server}`).
- `SERVER`: Servidor SQL Server (`(localdb)\MSSQLLocalDB`).
- `DATABASE`: Nombre de la base de datos (`AppDistribuidas_2026_DB`).
- `UID` / `PWD`: Credenciales de acceso.
- `HOST` / `PORT` / `DEBUG`: Parámetros del servidor HTTP Flask (`0.0.0.0`, `5000`, `True`).
- `connection_string()`: Genera la cadena de conexión completa con `TrustServerCertificate=yes`.

### 3.7. `app.py` — Fábrica y Punto de Entrada
- `create_app()`: Inicializa la aplicación Flask, carga la configuración de `Config`, habilita CORS mediante `CORS(app)` para permitir peticiones desde clientes multiplataforma (Web, Android, Desktop) y registra el blueprint de productos `products_bp`.

---

## 4. Catálogo de Endpoints de la API

| Método | Ruta | Función del Controlador | Descripción | Códigos de Respuesta HTTP |
|---|---|---|---|---|
| **GET** | `/api/products` | `get_products()` | Retorna la lista completa de productos registrados. | `200 OK`: Array JSON de productos.<br>`500 Internal Error`: Error interno o de BD. |
| **GET** | `/api/products/<id>` | `get_product(product_id)` | Retorna el detalle de un producto por su ID. | `200 OK`: Objeto JSON del producto.<br>`400 Bad Request`: ID inválido.<br>`404 Not Found`: No existe.<br>`500 Internal Error`: Error de BD. |
| **POST** | `/api/products` | `create_product()` | Crea y almacena un nuevo producto en la BD. | `201 Created`: Producto creado exitosamente.<br>`400 Bad Request`: Datos inválidos o faltantes.<br>`422 Unprocessable`: Límites de BD excedidos.<br>`500 / 503`: Error interno / servidor no disponible. |

### Ejemplos de Peticiones y Respuestas

#### 1. Obtener todos los productos (`GET /api/products`)
**Respuesta (`200 OK`)**:
```json
[
  {
    "id": 1,
    "name": "Laptop ThinkPad",
    "price": 1250.00,
    "stock": 15
  },
  {
    "id": 2,
    "name": "Mouse Inalámbrico",
    "price": 25.50,
    "stock": 50
  }
]
```

#### 2. Crear un producto (`POST /api/products`)
**Payload de solicitud (`Content-Type: application/json`)**:
```json
{
  "name": "Teclado Mecánico RGB",
  "price": 79.99,
  "stock": 30
}
```
**Respuesta de éxito (`201 Created`)**:
```json
{
  "status": "success",
  "mensaje": "Producto creado correctamente"
}
```
**Respuesta de error de validación (`400 Bad Request`)**:
```json
{
  "status": "error",
  "mensaje": "El precio debe ser mayor a 0."
}
```

---

## 5. Flujo de Ejecución de una Petición (Paso a Paso)

Ejemplo con la creación de un producto (`POST /api/products`):

```
1. Cliente envía POST /api/products con JSON en el body
2. Flask enruta la petición a create_product() en product_controller.py
3. El controlador obtiene y valida la presencia del cuerpo JSON (request.get_json())
4. El controlador invoca ProductService.create_product(name, price, stock)
5. ProductService ejecuta validate_product_data(...) aplicando las reglas de negocio
6. Si la validación pasa, ProductService llama a ProductDAL.create(...)
7. ProductDAL abre conexión con Database.get_connection()
8. ProductDAL ejecuta 'Exec products_insert_sp ?, ?, ?' con parámetros vinculados
9. ProductDAL realiza conn.commit() y cierra la conexión en finally: conn.close()
10. El controlador responde con HTTP 201 y mensaje de confirmación
```

---

## 6. Buenas Prácticas de Seguridad e Implementación

1. **Prevención de SQL Injection**: Todas las consultas a la base de datos emplean parámetros posicionales (`?`) mediante `pyodbc`, evitando concatenación directa de cadenas.
2. **Gestión Segura de Recursos**: Apertura y cierre explícito de conexiones y cursores dentro de bloques `try...finally` para evitar fugas de conexiones (*connection leaks*).
3. **Mapeo Tipado de Excepciones**: Las excepciones técnicas de la base de datos se capturan y traducen a códigos HTTP específicos para evitar exponer detalles internos vulnerables al cliente.
4. **Habilitación de CORS**: Configuración de `flask_cors` para permitir la integración transparente con clientes móviles, emuladores y navegadores.

---

## 7. Instrucciones de Ejecución

### Requisitos Previos
- Python 3.10 o superior.
- SQL Server (o SQL Server LocalDB) con la base de datos `AppDistribuidas_2026_DB`.
- Objeto de base de datos vista `products_vw` y procedimiento almacenado `products_insert_sp`.
- Driver `ODBC Driver 17 for SQL Server`.

### Pasos
```bash
# 1. Navegar al directorio del backend
cd backend

# 2. Instalar dependencias
pip install -r requirements.txt

# 3. Ejecutar el servidor
python app.py
```

El servidor iniciará en `http://localhost:5000` (o `http://0.0.0.0:5000`).
