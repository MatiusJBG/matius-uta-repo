# Práctica de Sistemas Distribuidos — API Flask y Cliente Flutter (MVC)

Este repositorio contiene la solución completa de la práctica, compuesta por un **backend en Python (Flask + SQL Server)** con arquitectura en capas y un **frontend móvil/web en Flutter** estructurado con el patrón **MVC (Modelo-Vista-Controlador)**.

---

## 1. Análisis y Arquitectura del Backend

El backend implementa una **Arquitectura en Capas (Layered Architecture)** con separación estricta de responsabilidades, Programación Orientada a Objetos e Inyección de Dependencias por constructor:

```
┌─────────────────────────────────────────────────────────────┐
│  1. CAPA DE CONTROLADORES (controllers/product_controller.py)│
│     - Define las rutas HTTP mediante Blueprints de Flask.    │
│     - Recibe las peticiones, procesa JSON y genera          │
│       respuestas HTTP estructuradas con códigos semánticos.  │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│  2. CAPA DE SERVICIOS (services/product_service.py)          │
│     - Contiene la lógica de negocio y validaciones estrictas │
│       (tipos de datos, longitudes, regex, límites numéricos).│
│     - Orquesta las llamadas hacia la capa de acceso a datos. │
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│  3. CAPA DE ACCESO A DATOS / DAL (dal/product_dal.py)        │
│     - ÚNICA capa autorizada a ejecutar SQL y stored procs.  │
│     - Emplea Database (dal/database.py) para abrir ODBC.    │
│     - Previene SQL Injection usando parámetros posicionales.│
│     - Mapea excepciones nativas de pyodbc a excepciones tipadas.
└──────────────────────────────┬──────────────────────────────┘
                               │
                               ▼
┌─────────────────────────────────────────────────────────────┐
│  4. BASE DE DATOS (SQL Server: AppDistribuidas_2026_DB)      │
│     - products_vw: Vista SQL para consultas de lectura.      │
│     - products_insert_sp: Stored procedure para inserciones. │
└─────────────────────────────────────────────────────────────┘
```

### Componentes Transversales del Backend
- **`models/product.py`**: Entidad `Product` (`@dataclass`) con `id`, `name`, `price`, `stock` y método `to_dict()`.
- **`config.py`**: Parámetros globales de conexión ODBC (`DRIVER`, `SERVER`, `DATABASE`, `UID`, `PWD`) y configuración del servidor (`HOST`, `PORT`, `DEBUG`).
- **`exceptions.py`**: Jerarquía de excepciones de aplicación (`ValidationError` [400], `NotFoundError` [404], `DatabaseConnectionError` [503], `DatabaseConflictError` [409], `DatabaseDataError` [422], `DatabaseInternalError` [500]).
- **`app.py`**: Fábrica `create_app()` que inicializa Flask, configura `CORS(app)` para clientes web/móviles y registra `products_bp`.

---

## 2. Catálogo de Endpoints de la API

| Método | Endpoint | Controlador | Descripción | Códigos HTTP |
|---|---|---|---|---|
| **GET** | `/api/products` | `get_products()` | Lista todos los productos registrados. | `200` (Array JSON), `500` |
| **GET** | `/api/products/<id>` | `get_product(id)` | Obtiene el detalle de un producto por su ID. | `200` (JSON), `400`, `404`, `500` |
| **POST** | `/api/products` | `create_product()` | Crea un nuevo producto validando sus campos. | `201` (Éxito), `400`, `422`, `500` |

### Estructura del JSON (`Product`)
```json
{
  "id": 1,
  "name": "Teclado Mecánico",
  "price": 85.50,
  "stock": 20
}
```

---

## 3. Arquitectura MVC del Frontend (Flutter)

El frontend en Flutter organiza el código siguiendo el patrón **MVC**:

```
┌─────────────────────────────────────────────────────────────┐
│  VIEW (views/)                                              │
│  - HomeView: Pantalla principal.                            │
│  - ProductForm: Formulario de captura y validación visual.  │
│  - ProductList: Lista reactiva con estados (cargando, lista,│
│    vacío, error con reintento).                             │
└───────────────▲──────────────────────────────┬──────────────┘
                │ escucha (ListenableBuilder)  │ invoca acciones
                │                              ▼
┌───────────────┴─────────────────────────────────────────────┐
│  CONTROLLER (controllers/product_controller.dart)           │
│  - ChangeNotifier que almacena estado: products, loading,    │
│    errorMessage. Expone loadProducts() y createProduct().    │
└───────────────▲──────────────────────────────┬──────────────┘
                │                              │ usa
                │                              ▼
┌───────────────┴─────────────────────────────────────────────┐
│  MODEL & SERVICES (models/product.dart, services/product_api)│
│  - Product: Entidad con serialización fromJson / toJson.    │
│  - ProductApi: Comunicación HTTP con timeouts y manejo de   │
│    errores de red y respuestas del backend.                 │
└─────────────────────────────────────────────────────────────┘
```

---

## 4. Estructura Completa del Repositorio

```
practicapy/
├── README.md                           # Documentación general del proyecto
├── backend/
│   ├── README.md                       # Documentación técnica exhaustiva del backend
│   ├── app.py                          # Punto de entrada / fábrica Flask
│   ├── config.py                       # Configuración y cadena de conexión ODBC
│   ├── exceptions.py                   # Excepciones personalizadas tipadas
│   ├── requirements.txt                # Dependencias Python
│   ├── models/
│   │   └── product.py                  # Entidad Product
│   ├── dal/
│   │   ├── database.py                 # Conexión ODBC con pyodbc
│   │   └── product_dal.py              # Consultas y procedimientos SQL
│   ├── services/
│   │   └── product_service.py          # Validaciones y reglas de negocio
│   └── controllers/
│       └── product_controller.py       # Rutas HTTP (/api/products)
└── frontend/practica/
    ├── pubspec.yaml                    # Dependencias Flutter (http: ^1.2.0)
    ├── lib/
    │   ├── main.dart                   # runApp(...)
    │   ├── app.dart                    # PracticaApp (MaterialApp)
    │   ├── config/
    │   │   └── api_config.dart         # Configuración dinámica de URL base
    │   ├── models/
    │   │   └── product.dart            # Modelo Product (fromJson/toJson)
    │   ├── services/
    │   │   └── product_api.dart        # Cliente HTTP (fetchProducts, createProduct)
    │   ├── controllers/
    │   │   └── product_controller.dart # Controlador de estado ChangeNotifier
    │   └── views/
    │       ├── home_view.dart          # Vista principal
    │       └── widgets/
    │           ├── product_list.dart   # Widget de listado y estados
    │           └── product_form.dart   # Formulario de alta de productos
    └── test/
        └── widget_test.dart            # Pruebas unitarias/widget con MockClient
```

---

## 5. Instrucciones de Ejecución

### 5.1 Backend (Python / Flask)

```bash
# Entrar a la carpeta backend
cd backend

# Instalar dependencias
pip install -r requirements.txt

# Ejecutar el backend
python app.py
```
> El backend quedará escuchando en `http://localhost:5000`.

### 5.2 Frontend (Flutter)

```bash
# Entrar a la carpeta de la app Flutter
cd frontend/practica

# Descargar dependencias
flutter pub get

# Ejecutar en el dispositivo deseado (Web, Windows, Android Emulator)
flutter run
```

Para correr las pruebas automáticas del cliente:
```bash
flutter test
```

---

## 6. Configuración de Red y Conectividad

El archivo `frontend/practica/lib/config/api_config.dart` resuelve automáticamente la URL base del backend según el entorno de ejecución:
- **Android Emulator**: `http://10.0.2.2:5000` (acceso al host local de la máquina de desarrollo).
- **Web / Windows / iOS Simulator**: `http://localhost:5000`.

---

## 7. Verificaciones Realizadas

- Backend probado e inicializado correctamente sin errores de importación.
- `flutter test` ejecutado exitosamente con 100% de pruebas aprobadas (`All tests passed!`).
