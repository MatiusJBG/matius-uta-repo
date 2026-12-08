"""Tokens JWT y proteccion de endpoints por permiso.

El token lleva el rol y la lista de permisos. Asi, si Azure SQL se cae, quien ya inicio
sesion sigue autorizado sin consultar la base (contingencia). La contrapartida es que un
cambio de permisos solo se aplica cuando el token vence (JWT_TTL_MINUTES).
"""
import datetime as dt
import os
from functools import wraps

import jwt
from flask import g, request

from .errors import ApiError


def _secreto() -> str:
    return os.environ["JWT_SECRET"]


def _ttl_minutos() -> int:
    return int(os.environ.get("JWT_TTL_MINUTES", "120"))


def emitir_token(usuario: dict) -> tuple[str, int]:
    ahora = dt.datetime.now(dt.timezone.utc)
    segundos = _ttl_minutos() * 60
    claims = {
        "sub": str(usuario["id_usuario"]),
        "correo": usuario["correo"],
        "rol": usuario["rol"],
        "permisos": usuario["permisos"],
        "id_paciente": usuario.get("id_paciente"),
        "id_medico": usuario.get("id_medico"),
        "id_laboratorista": usuario.get("id_laboratorista"),
        "iat": ahora,
        "exp": ahora + dt.timedelta(seconds=segundos),
    }
    return jwt.encode(claims, _secreto(), algorithm="HS256"), segundos


def _claims_de_la_peticion() -> dict:
    cabecera = request.headers.get("Authorization", "")
    if not cabecera.startswith("Bearer ") or len(cabecera) < 8:
        raise ApiError(401, "Falta el token de sesion.")
    try:
        return jwt.decode(cabecera[7:], _secreto(), algorithms=["HS256"], options={"require": ["exp", "sub"]})
    except jwt.ExpiredSignatureError:
        raise ApiError(401, "La sesion expiro, inicie sesion nuevamente.")
    except jwt.InvalidTokenError:
        raise ApiError(401, "Token de sesion invalido.")


def requiere_sesion(f):
    @wraps(f)
    def envoltura(*args, **kwargs):
        g.usuario = _claims_de_la_peticion()
        return f(*args, **kwargs)

    return envoltura


def requiere_permiso(codigo: str):
    def decorador(f):
        @wraps(f)
        def envoltura(*args, **kwargs):
            g.usuario = _claims_de_la_peticion()
            if codigo not in g.usuario.get("permisos", []):
                raise ApiError(403, "No tiene permiso para esta operacion.")
            return f(*args, **kwargs)

        return envoltura

    return decorador
