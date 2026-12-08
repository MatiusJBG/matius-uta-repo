from flask import Flask
from flask_cors import CORS

from config import Config
from controllers.product_controller import products_bp


def create_app() -> Flask:
    app = Flask(__name__)
    app.config.from_object(Config)
    CORS(app)

    # Registro de controladores (blueprints)
    app.register_blueprint(products_bp)

    return app


app = create_app()


if __name__ == "__main__":
    app.run(
        host=Config.HOST,
        port=Config.PORT,
        debug=Config.DEBUG,
    )
