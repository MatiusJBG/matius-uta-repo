import threading
import time
from flask import Flask, jsonify, request
import pyodbc

app = Flask(__name__)

def getConection():
    return pyodbc.connect(
        "DRIVER={ODBC Driver 17 for SQL Server};"
        "SERVER=(localdb)\\MSSQLLocalDB;"
        "DATABASE=AppDistribuidas_2026_DB;"
        "UID=sa;"
        "PWD=admin;"
        "TrustServerCertificate=yes;"
    )

@app.route('/test-db', methods=['GET'])
def test_db():
    try:
        conn = getConection()
        cursor = conn.cursor()

        cursor.execute("SELECT DB_NAME()")
        database = cursor.fetchone()[0]
        cursor.close()
        conn.close()

        return jsonify({
            "mensaje": "Conexion Exitosa",
            "base_datos": database
        }), 200

    except Exception as e:
        return jsonify({
            "mensaje": "Error",
            "error": str(e)
        }), 500

### USAR VIEW PR
@app.route('/api/products', methods=['GET'])
def getproducts():
    try:
        conn = getConection()
        cursor = conn.cursor()

        # SE AGREGA VERSION AL SELECT
        cursor.execute(
            "SELECT ID as id, NOMBRE as name, PRECIO as price, STOCK as stock, "
            "CONVERT(bigint, ROW_VERSION) as version FROM dbo.products_vw"
        )
        products = []

        for row in cursor.fetchall():
            products.append({
                "id": row.id,
                "name": row.name,
                "price": float(row.price) if row.price is not None else 0.0,
                "stock": row.stock,
                "version": row.version
            })

        cursor.close()
        conn.close()
        return jsonify(products), 200

    except Exception as e:
        return jsonify({
            "mensaje": "Error al consultar los productos",
            "error": str(e)
        }), 500

@app.route("/api/products/<int:id>", methods=['GET'])
def get_product(id):
    try:
        conn = getConection()
        cursor = conn.cursor()

        # SE AGREGA VERSION AL SELECT
        cursor.execute(
            "SELECT ID as id, NOMBRE as name, STOCK as stock, PRECIO as price, "
            "CONVERT(bigint, ROW_VERSION) as version FROM dbo.products_vw WHERE ID = ?",
            id
        )
        row = cursor.fetchone()

        cursor.close()
        conn.close()

        if row:
            return jsonify({
                "id": row.id,
                "name": row.name,
                "price": float(row.price) if row.price is not None else 0.0,
                "stock": row.stock,
                "version": row.version
            }), 200

        return jsonify({
            "mensaje": "Producto inexistente"
        }), 404

    except Exception as e:
        return jsonify({
            "mensaje": "error",
            "error": str(e)
        }), 500

## SP INSERT
@app.route('/api/products', methods=['POST'])
def create_product():
    try:
        data = request.get_json()
        if not data:
            return jsonify({"mensaje": "No existen datos validos"}), 400

        names = data.get("name")
        price = data.get("price")
        stock = data.get("stock")

        if not names or price is None or stock is None:
            return jsonify({"mensaje": "Faltan campos obligatorios: name, price o stock"}), 400

        conn = getConection()
        cursor = conn.cursor()

        # Corrección: oroducts_insert_sp -> products_insert_sp
        cursor.execute(
            "EXEC products_insert_sp ?, ?, ?", names, price, stock
        )

        conn.commit()
        cursor.close()
        conn.close()

        return jsonify({"mensaje": "Producto creado correctamente"}), 201

    except Exception as e:
        return jsonify({
            "mensaje": "Error al crear el producto",
            "error": str(e)
        }), 500

## UPDATE SIN CONTROLES
@app.route("/api/products", methods=['PUT'])
def update_products():
    try:
        data = request.get_json()
        if not data:
            return jsonify({"error": "Sin data"}), 400

        conn = getConection()
        cursor = conn.cursor()

        time.sleep(5)

        # Corrección: WHERE id=?, parámetros desempaquetados correctamente
        cursor.execute(
            "UPDATE dbo.PRODUCTOS SET NOMBRE=?, PRECIO=?, STOCK=? WHERE ID=?",
            data.get('name'), data.get('price'), data.get('stock'), data.get('id')
        )

        if cursor.rowcount == 0:
            conn.rollback()
            cursor.close()
            conn.close()
            return jsonify({"msg": "registro no encontrado"}), 404

        conn.commit()
        cursor.close()
        conn.close()

        return jsonify({"msg": "Actualizacion hecha exitosamente"}), 200

    except Exception as e:
        return jsonify({
            'error': 'Error al actualizar',
            'msg': str(e)
        }), 500

product_lock = threading.Lock()

## UPDATE CON PESSIMISTIC LOCK (LOCK EN MEMORIA)
@app.route("/api/products/lock", methods=['PUT'])
def update_lock():
    try:
        data = request.get_json()
        if not data:
            return jsonify({"msg": "Falta informacion"}), 400

        with product_lock:
            conn = getConection()
            cursor = conn.cursor()

            cursor.execute(
                "UPDATE dbo.PRODUCTOS SET NOMBRE=?, PRECIO=?, STOCK=? WHERE ID=?",
                data.get("name"), data.get("price"), data.get("stock"), data.get("id")
            )

            if cursor.rowcount == 0:
                conn.rollback()
                cursor.close()
                conn.close()
                return jsonify({"msg": "Registro no encontrado"}), 404

            conn.commit()
            cursor.close()
            conn.close()

        return jsonify({"msg": "Actualizacion realizada correctamente"}), 200

    except Exception as e:
        return jsonify({
            "msg": "Error al actualizar",
            "error": str(e)
        }), 500

## UPDATE CON OPTIMISTIC LOCKING (VERSION CONTROL)
@app.route("/api/products/version", methods=['PUT'])
def update_version():
    try:
        data = request.get_json()
        if not data:
            return jsonify({"msg": "Datos incompletos"}), 400

        if data.get("version") is None or data.get("id") is None:
            return jsonify({"msg": "Falta parametro (version o id)"}), 400

        # Corrección: llamada a getConection()
        conn = getConection()
        cursor = conn.cursor()

        cursor.execute(
            "UPDATE dbo.PRODUCTOS SET NOMBRE=?, PRECIO=?, STOCK=? "
            "WHERE ID=? AND CONVERT(bigint, Versions)=?",
            data.get('name'), data.get('price'), data.get('stock'), data.get('id'), data.get('version')
        )

        if cursor.rowcount == 0:
            conn.rollback()
            cursor.close()
            conn.close()
            # Conflicto de versión o no existe
            return jsonify({"msg": "Conflicto de concurrencia: el producto fue modificado por otra transaccion o no existe"}), 409

        conn.commit()
        cursor.close()
        conn.close()

        return jsonify({"msg": "Producto actualizado con exito"}), 200

    except Exception as e:
        return jsonify({"msg": "Error al actualizar", "error": str(e)}), 500

if __name__ == '__main__':
    # Para levantar la segunda instancia solo cambias port=5001
    app.run(host='0.0.0.0', port=5000, debug=True)