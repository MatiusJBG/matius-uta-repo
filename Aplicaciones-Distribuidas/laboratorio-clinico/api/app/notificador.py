"""Servicio de notificaciones: toma correos PENDIENTES de la base y los envia.

Pueden ejecutarse varios notificadores a la vez (uno por VM): cada correo se "reclama" con
UPDLOCK + READPAST, asi dos notificadores nunca toman el mismo y no se envia dos veces.
Si el envio falla se reintenta con espera creciente; tras NOTIF_MAX_INTENTOS queda en ERROR.
"""
import logging
import os

from .correo import CorreoError, enviar
from .db import conexion, fetch_one
from .mensajes import componer

log = logging.getLogger("notificador")


def _max_intentos() -> int:
    return int(os.environ.get("NOTIF_MAX_INTENTOS", "3"))


def _backoff() -> int:
    return int(os.environ.get("NOTIF_BACKOFF_SEGUNDOS", "5"))


RECLAMAR = """
SET NOCOUNT ON;
;WITH cola AS (
    SELECT TOP (?) *
    FROM dbo.notificacion WITH (UPDLOCK, READPAST, ROWLOCK)
    WHERE estado = 'PENDIENTE' AND proximo_intento <= SYSUTCDATETIME()
    ORDER BY id_notificacion
)
UPDATE cola
   SET estado = 'ENVIANDO', intentos = intentos + 1, proximo_intento = SYSUTCDATETIME()
OUTPUT inserted.id_notificacion, inserted.id_usuario, inserted.id_solicitud, inserted.tipo, inserted.intentos;
"""

# Si un notificador se cae a mitad de un envio, el correo queda en ENVIANDO: se devuelve a la cola.
RESCATAR = """
UPDATE dbo.notificacion SET estado = 'PENDIENTE'
WHERE estado = 'ENVIANDO' AND proximo_intento < DATEADD(SECOND, -120, SYSUTCDATETIME());
"""

DATOS = """
SELECT u.correo, CONCAT(p.nombres, ' ', p.apellidos) AS nombre, s.codigo, s.total,
       CONVERT(VARCHAR(16), f.inicio, 120) AS inicio,
       (SELECT TOP (1) pg.motivo_rechazo FROM dbo.pago pg
         WHERE pg.id_solicitud = s.id_solicitud AND pg.estado = 'RECHAZADO' ORDER BY pg.id_pago DESC) AS motivo
FROM dbo.usuario u
LEFT JOIN dbo.paciente p  ON p.id_usuario = u.id_usuario
LEFT JOIN dbo.solicitud s ON s.id_solicitud = ?
LEFT JOIN dbo.cita c      ON c.id_cita = s.id_cita
LEFT JOIN dbo.franja f    ON f.id_franja = c.id_franja
WHERE u.id_usuario = ?
"""


def _marcar_enviada(conn, id_notificacion):
    conn.cursor().execute(
        "UPDATE dbo.notificacion SET estado = 'ENVIADA', fecha_envio = SYSUTCDATETIME(), detalle_error = NULL "
        "WHERE id_notificacion = ? AND estado = 'ENVIANDO'", (id_notificacion,))


def _marcar_fallo(conn, id_notificacion, intentos, error):
    definitivo = intentos >= _max_intentos()
    conn.cursor().execute(
        "UPDATE dbo.notificacion SET estado = ?, detalle_error = ?, "
        "proximo_intento = DATEADD(SECOND, ?, SYSUTCDATETIME()) WHERE id_notificacion = ? AND estado = 'ENVIANDO'",
        ("ERROR" if definitivo else "PENDIENTE", str(error)[:300], _backoff() * intentos, id_notificacion))


def procesar_lote(tamano: int = 10) -> int:
    """Reclama y envia hasta `tamano` correos. Devuelve cuantos proceso."""
    with conexion() as conn:
        conn.cursor().execute(RESCATAR)
        lote = conn.cursor().execute(RECLAMAR, (tamano,)).fetchall()
        for n in lote:
            try:
                datos = fetch_one(DATOS, (n.id_solicitud, n.id_usuario)) or {}
                asunto, html = componer(n.tipo, datos)
                enviar(datos.get("correo", ""), datos.get("nombre", ""), asunto, html)
                _marcar_enviada(conn, n.id_notificacion)
            except CorreoError as exc:
                log.warning("Envio fallido id=%s intento=%s: %s", n.id_notificacion, n.intentos, exc)
                _marcar_fallo(conn, n.id_notificacion, n.intentos, exc)
            except Exception as exc:  # noqa: BLE001 - un correo defectuoso no debe detener a los demas
                log.exception("Error inesperado id=%s", n.id_notificacion)
                _marcar_fallo(conn, n.id_notificacion, n.intentos, f"Error interno: {type(exc).__name__}")
        return len(lote)
