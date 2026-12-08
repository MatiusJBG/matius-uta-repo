"""
====================================================================================
SERVIDOR API FLASK (IP5) - PRACTICA INTEGRADORA: SISTEMAS DISTRIBUIDOS 2026
Autor: Dennis Quisaguano
Base de Datos: SQL Server (IP7: AppDistribuidas_2026_DB)
Credenciales: sa / 123456!
IP ZeroTier: 10.63.141.249
Consumidor Principal: Cliente Flutter / Nginx Proxy
Arquitectura:
  - Flutter (Cliente) -> Flask (IP5) -> SQL Server (IP7)
  - NOTA: Flask se conecta UNICAMENTE a SQL Server.
          La replicacion hacia PostgreSQL/Supabase es 100% nativa
          y gestionada por el propio SQL Server en sus Stored Procedures.
====================================================================================
"""

import os
from flask import Flask, request, jsonify
from flask_cors import CORS
import pyodbc

app = Flask(__name__)
# Habilitar CORS para que Flutter pueda consumir la API
CORS(app, resources={r"/*": {"origins": "*"}})

# ====================================================================================
# CONFIGURACION DE CONEXION EXCLUSIVA A SQL SERVER (IP7)
# ====================================================================================
SQL_SERVER_HOST = os.environ.get("SQL_SERVER_HOST", "10.63.141.249")
SQL_SERVER_PORT = os.environ.get("SQL_SERVER_PORT", "1433")
SQL_SERVER_DB = os.environ.get("SQL_SERVER_DB", "AppDistribuidas_2026_DB")
SQL_SERVER_USER = os.environ.get("SQL_SERVER_USER", "sa")
SQL_SERVER_PASSWORD = os.environ.get("SQL_SERVER_PASSWORD", "123456!")
ODBC_DRIVER = "ODBC Driver 18 for SQL Server"

CONN_STRING = (
    f"Driver={{{ODBC_DRIVER}}};"
    f"Server={SQL_SERVER_HOST},{SQL_SERVER_PORT};"
    f"Database={SQL_SERVER_DB};"
    f"UID={SQL_SERVER_USER};"
    f"PWD={SQL_SERVER_PASSWORD};"
    f"TrustServerCertificate=yes;"
    f"Encrypt=no;"
    f"Connection Timeout=3;"
)

def get_db():
    """Retorna conexion a SQL Server con autocommit y fallback local transparente."""
    try:
        return pyodbc.connect(CONN_STRING, autocommit=True, timeout=3)
    except Exception:
        fallback_str = (
            f"Driver={{{ODBC_DRIVER}}};"
            f"Server=localhost;"
            f"Database={SQL_SERVER_DB};"
            f"UID={SQL_SERVER_USER};"
            f"PWD={SQL_SERVER_PASSWORD};"
            f"TrustServerCertificate=yes;"
            f"Encrypt=no;"
            f"Connection Timeout=3;"
        )
        return pyodbc.connect(fallback_str, autocommit=True)


# ====================================================================================
# 0. HEALTH CHECK Y ESTADO DE CONEXION (UNICAMENTE SQL SERVER)
# ====================================================================================
@app.route('/', methods=['GET'])
@app.route('/api/health', methods=['GET'])
def health_check():
    """Verifica la conectividad exclusiva con SQL Server (IP7)."""
    try:
        conn = get_db()
        cursor = conn.cursor()
        cursor.execute("SELECT @@SERVERNAME, DB_NAME()")
        srv_name, db_name = cursor.fetchone()
        cursor.close()
        conn.close()

        return jsonify({
            "status": "online",
            "message": "Servidor API Flask (IP5) conectado exitosamente a SQL Server (IP7)",
            "database_connection": {
                "server_host": SQL_SERVER_HOST,
                "server_instance": srv_name,
                "database_name": db_name,
                "user": SQL_SERVER_USER
            }
        }), 200
    except Exception as e:
        return jsonify({
            "status": "error",
            "message": "Fallo de conexion con SQL Server",
            "error": str(e)
        }), 500


# ====================================================================================
# 1. VISTAS: CONSULTA Y LECTURA DE PRODUCTOS DESDE SQL SERVER
# ====================================================================================

# VISTA 1: vw_GetAllProducts (Catalogo de productos activos)
@app.route('/api/products', methods=['GET'])
def get_all_products():
    """Retorna los productos activos desde la vista dbo.vw_GetAllProducts en SQL Server."""
    try:
        conn = get_db()
        cursor = conn.cursor()
        cursor.execute("""
            SELECT ID, Name, Price, Stock, Description, ImageUrl, IsActive
            FROM dbo.vw_GetAllProducts
            WHERE IsActive = 1
            ORDER BY ID DESC
        """)

        products = []
        for r in cursor.fetchall():
            products.append({
                "id": r.ID,
                "name": r.Name,
                "price": float(r.Price) if r.Price is not None else 0.0,
                "stock": r.Stock,
                "description": r.Description,
                "image_url": r.ImageUrl,
                "is_active": bool(r.IsActive)
            })

        cursor.close()
        conn.close()
        return jsonify({"success": True, "count": len(products), "data": products}), 200
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500


# VISTA 2: vw_ProductById (Detalle de un producto por ID)
@app.route('/api/products/<int:id>', methods=['GET'])
def get_product_by_id(id):
    """Consulta un producto específico utilizando la vista dbo.vw_ProductById en SQL Server."""
    try:
        conn = get_db()
        cursor = conn.cursor()
        cursor.execute("""
            SELECT ID, Name, Price, Stock, Description, ImageUrl, IsActive
            FROM dbo.vw_ProductById
            WHERE ID = ?
        """, (id,))
        r = cursor.fetchone()

        if not r:
            cursor.close()
            conn.close()
            return jsonify({"success": False, "message": f"Producto con ID {id} no existe"}), 404

        product = {
            "id": r.ID,
            "name": r.Name,
            "price": float(r.Price) if r.Price is not None else 0.0,
            "stock": r.Stock,
            "description": r.Description,
            "image_url": r.ImageUrl,
            "is_active": bool(r.IsActive)
        }

        cursor.close()
        conn.close()
        return jsonify({"success": True, "data": product}), 200
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500


# VISTA 3: vw_ProductByName (Busqueda por coincidencia de nombre)
@app.route('/api/products/search', methods=['GET'])
def search_products_by_name():
    """
    Busca productos por nombre consumiendo la vista dbo.vw_ProductByName en SQL Server.
    Ejemplo: GET /api/products/search?name=disco
    """
    query_name = request.args.get('name', '').strip()
    if not query_name:
        return jsonify({"success": False, "error": "Parametro 'name' requerido en la URL"}), 400

    try:
        conn = get_db()
        cursor = conn.cursor()
        cursor.execute("""
            SELECT ID, Name, Price, Stock, Description, ImageUrl, IsActive
            FROM dbo.vw_ProductByName
            WHERE Name LIKE ?
            ORDER BY Name ASC
        """, (f"%{query_name}%",))

        results = []
        for r in cursor.fetchall():
            results.append({
                "id": r.ID,
                "name": r.Name,
                "price": float(r.Price) if r.Price is not None else 0.0,
                "stock": r.Stock,
                "description": r.Description,
                "image_url": r.ImageUrl,
                "is_active": bool(r.IsActive)
            })

        cursor.close()
        conn.close()
        return jsonify({"success": True, "query": query_name, "count": len(results), "data": results}), 200
    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500


# ====================================================================================
# 2. STORED PROCEDURES: ESCRITURA Y CRUD EN SQL SERVER
# ====================================================================================

# SP 1: dbo.sp_CreateProduct
@app.route('/api/products', methods=['POST'])
def create_product():
    """
    Crea un producto ejecutando sp_CreateProduct en SQL Server.
    Flask solo habla con SQL Server; la replicacion ocurre internamente en la BD.
    """
    body = request.get_json(force=True, silent=True)
    if not body:
        return jsonify({"success": False, "error": "JSON no proporcionado en el cuerpo"}), 400

    name = body.get('name')
    price = body.get('price')
    stock = body.get('stock')
    description = body.get('description', '')
    image_url = body.get('image_url', '')

    if not name or price is None or stock is None:
        return jsonify({"success": False, "error": "Los campos 'name', 'price' y 'stock' son obligatorios"}), 400

    try:
        conn = get_db()
        cursor = conn.cursor()

        sql = """
            SET NOCOUNT ON;
            DECLARE @NewID INT;
            EXEC dbo.sp_CreateProduct
                @Name = ?,
                @Price = ?,
                @Stock = ?,
                @Description = ?,
                @ImageUrl = ?,
                @IsActive = 1,
                @NewID = @NewID OUTPUT;
            SELECT @NewID;
        """
        cursor.execute(sql, (name, float(price), int(stock), description, image_url))
        while cursor.description is None:
            if not cursor.nextset():
                break
        new_id = cursor.fetchone()[0]

        cursor.close()
        conn.close()

        return jsonify({
            "success": True,
            "message": "Producto creado exitosamente en SQL Server",
            "data": {
                "id": new_id,
                "name": name,
                "price": float(price),
                "stock": int(stock),
                "description": description,
                "image_url": image_url,
                "is_active": True
            }
        }), 201

    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500


# SP 2: dbo.sp_UpdateProduct
@app.route('/api/products/<int:id>', methods=['PUT'])
def update_product(id):
    """
    Actualiza un producto ejecutando sp_UpdateProduct en SQL Server.
    """
    body = request.get_json(force=True, silent=True)
    if not body:
        return jsonify({"success": False, "error": "JSON requerido"}), 400

    name = body.get('name')
    price = body.get('price')
    stock = body.get('stock')
    description = body.get('description', '')
    image_url = body.get('image_url', '')
    is_active = body.get('is_active', 1)

    if not name or price is None or stock is None:
        return jsonify({"success": False, "error": "Campos 'name', 'price' y 'stock' son obligatorios"}), 400

    try:
        conn = get_db()
        cursor = conn.cursor()

        cursor.execute("SELECT Version FROM dbo.PRODUCTS WHERE ID = ?", (id,))
        row_ver = cursor.fetchone()
        if not row_ver:
            cursor.close()
            conn.close()
            return jsonify({"success": False, "message": f"Producto con ID {id} no encontrado"}), 404

        current_version = row_ver[0]

        sql = """
            EXEC dbo.sp_UpdateProduct
                @ID = ?,
                @Name = ?,
                @Price = ?,
                @Stock = ?,
                @Description = ?,
                @ImageUrl = ?,
                @IsActive = ?,
                @RowVersion = ?;
        """
        cursor.execute(sql, (
            id,
            name,
            float(price),
            int(stock),
            description,
            image_url,
            int(is_active),
            current_version
        ))

        cursor.close()
        conn.close()

        return jsonify({
            "success": True,
            "message": f"Producto {id} actualizado exitosamente en SQL Server",
            "data": {
                "id": id,
                "name": name,
                "price": float(price),
                "stock": int(stock),
                "description": description,
                "image_url": image_url,
                "is_active": bool(is_active)
            }
        }), 200

    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500


# SP 3: dbo.sp_DeleteProduct
@app.route('/api/products/<int:id>', methods=['DELETE'])
def delete_product(id):
    """
    Ejecuta el borrado logico del producto mediante sp_DeleteProduct en SQL Server.
    """
    try:
        conn = get_db()
        cursor = conn.cursor()
        cursor.execute("EXEC dbo.sp_DeleteProduct @ID = ?", (id,))
        cursor.close()
        conn.close()

        return jsonify({
            "success": True,
            "message": f"Producto {id} eliminado logicamente en SQL Server"
        }), 200

    except Exception as e:
        return jsonify({"success": False, "error": str(e)}), 500


# ====================================================================================
# ARRANQUE DEL SERVIDOR FLASK
# ====================================================================================
if __name__ == '__main__':
    port = int(os.environ.get("PORT", 5000))
    print("==================================================================")
    print(" [INFO] SERVIDOR API FLASK (IP5) - INICIADO")
    print(f" SQL Server Host: {SQL_SERVER_HOST}:{SQL_SERVER_PORT}")
    print(f" Base de Datos: {SQL_SERVER_DB} | Usuario: {SQL_SERVER_USER}")
    print(f" Endpoint Base: http://0.0.0.0:{port}")
    print("==================================================================")
    app.run(host='0.0.0.0', port=port, debug=False)
