import os

from flask import Flask


def create_app() -> Flask:
    app = Flask(__name__)
    app.config["INSTANCE_NAME"] = os.environ.get("INSTANCE_NAME", "api-local")
    app.json.ensure_ascii = False
    app.json.sort_keys = False

    from . import (admin, auth, citas, examenes, fuente, health, notificaciones, pagos, reportes, resultados, soap,
                   tratamientos, usuarios)
    from .errors import registrar_manejadores

    registrar_manejadores(app)
    for modulo in (health, auth, examenes, citas, pagos, resultados, tratamientos, notificaciones, admin, usuarios,
                   reportes, soap):
        app.register_blueprint(modulo.bp)

    @app.after_request
    def add_instance_header(response):
        # Permite comprobar que instancia atendio cada peticion (evidencia del balanceo).
        response.headers["X-Instance"] = app.config["INSTANCE_NAME"]
        return fuente.encabezados(response)

    return app
