from flask import Flask, request, jsonify
import secrets
from datetime import datetime, timedelta

app = Flask(__name__)

#nueva parte

token_actual = "None"
expiracion_token = None

datos = [
    {"id":1, "nombre":"Matias"},
    {"id":2, "nombre":"Ara"}
]

def generar_token():
    return secrets.token_urlsafe(32)

@app.route("/token", methods=["GET"])
def obtener_token():
    global token_actual, expiracion_token
    token_actual = generar_token()
    expiracion_token = datetime.utcnow() + timedelta(seconds=20)
    return jsonify({
        "token":token_actual,
        "expiracion":expiracion_token.isoformat() + "Z"
    })

def validar_token():
    global token_actual, expiracion_token
    auth = request.headers.get("Authorization")
    if not auth or not auth .startswith("Bearer "):
        return False
    token = auth.split(" ")[1]
    if token != token_actual:
        return False
    if datetime.utcnow() > expiracion_token:
        return False
    return True

@app.route("/")
def inicio():
    return jsonify({
        "mensaje":"Api funcionando correctamente"
    })

@app.route("/datos")
def obtener_datos():
    if not validar_token():
        return({
            "mensaje":"No authorizado, token expirado",
            "error":"401"
        })
    return jsonify(datos)

if __name__ == "__main__":
    app.run(debug=True)

