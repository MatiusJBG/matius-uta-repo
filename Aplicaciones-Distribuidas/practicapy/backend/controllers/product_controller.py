from flask import Blueprint, jsonify, request

from config import Config
from dal.database import Database
from dal.product_dal import ProductDAL
from exceptions import AppException, NotFoundError
from services.product_service import ProductService

products_bp = Blueprint("products", __name__, url_prefix="/api/products")

_database = Database(Config.connection_string())
_product_dal = ProductDAL(_database)
_product_service = ProductService(_product_dal)


@products_bp.route("", methods=["GET"])
def get_products():
    try:
        products = _product_service.list_products()
        return jsonify([product.to_dict() for product in products]), 200
    except AppException as e:
        return jsonify({"status": "error", "mensaje": e.message}), e.status_code
    except Exception as e:
        return jsonify(
            {
                "status": "error",
                "mensaje": "Error interno al consultar los productos.",
                "error": str(e),
            }
        ), 500


@products_bp.route("/<int:product_id>", methods=["GET"])
def get_product(product_id):
    try:
        product = _product_service.get_product(product_id)
        if product is None:
            raise NotFoundError(f"Producto con id {product_id} no existe.")
        return jsonify(product.to_dict()), 200
    except AppException as e:
        return jsonify({"status": "error", "mensaje": e.message}), e.status_code
    except Exception as e:
        return jsonify(
            {
                "status": "error",
                "mensaje": "Error interno al consultar el producto.",
                "error": str(e),
            }
        ), 500

@products_bp.route("", methods=["POST"])
def create_product():
    try:
        data = request.get_json(silent=True)
        if not data or not isinstance(data, dict):
            return jsonify(
                {
                    "status": "error",
                    "mensaje": "Cuerpo de solicitud inválido. Debe enviar un JSON con los campos 'name', 'price' y 'stock'.",
                }
            ), 400

        name = data.get("name")
        price = data.get("price")
        stock = data.get("stock")

        _product_service.create_product(name, price, stock)
        return jsonify({"status": "success", "mensaje": "Producto creado correctamente"}), 201
    except AppException as e:
        return jsonify({"status": "error", "mensaje": e.message}), e.status_code
    except Exception as e:
        return jsonify(
            {
                "status": "error",
                "mensaje": "Error inesperado al crear el producto.",
                "error": str(e),
            }
        ), 500


