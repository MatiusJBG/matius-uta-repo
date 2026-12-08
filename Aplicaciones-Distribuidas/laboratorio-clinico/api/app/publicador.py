"""Publicador (productor Kafka): lee la cola de cambios de Azure SQL y la publica en el topico.

Patron "transactional outbox": los triggers escriben el cambio en dbo.cola_replicacion dentro de la MISMA
transaccion que el dato, asi que un cambio nunca se pierde ni se publica sin haberse guardado. Este proceso:
  1. reclama un lote (UPDLOCK + READPAST: varios publicadores no se pisan),
  2. lo publica en Kafka con acks=all e idempotencia (la clave es tabla:id, asi los cambios de una misma fila
     caen en la misma particion y conservan su orden),
  3. solo cuando Kafka confirma, marca el evento como PUBLICADO.
Si Kafka no responde, el evento vuelve a PENDIENTE sin gastar intentos. Si el proceso muere entre publicar y marcar,
el evento se rescata y se publica de nuevo: los consumidores son idempotentes.
"""
import json
import logging
import os

from confluent_kafka import KafkaException, Producer

from . import kafka_cfg
from .db import conexion

log = logging.getLogger("publicador")

RECLAMAR = """
SET NOCOUNT ON;
;WITH lote AS (
    SELECT TOP (?) * FROM dbo.cola_replicacion WITH (UPDLOCK, READPAST, ROWLOCK)
    WHERE estado = 'PENDIENTE' AND proximo_intento <= SYSUTCDATETIME() ORDER BY id_evento
)
UPDATE lote SET estado = 'PROCESANDO', intentos = intentos + 1, proximo_intento = SYSUTCDATETIME()
OUTPUT inserted.id_evento, inserted.tabla, inserted.id_registro, inserted.operacion;
"""
RESCATAR = ("UPDATE dbo.cola_replicacion SET estado = 'PENDIENTE' "
            "WHERE estado = 'PROCESANDO' AND proximo_intento < DATEADD(SECOND, -120, SYSUTCDATETIME())")


def _espera(intentos: int) -> int:
    return min(int(os.environ.get("REPL_BACKOFF_MAX", "60")), int(os.environ.get("REPL_BACKOFF_SEGUNDOS", "5")) * max(intentos, 1))


def _productor() -> Producer:
    return Producer({**kafka_cfg.base(), "acks": "all", "enable.idempotence": True, "linger.ms": 5,
                     "message.timeout.ms": 8000, "socket.timeout.ms": 5000})


def publicar_lote(productor: Producer, tamano: int = 100) -> int:
    with conexion() as conn:
        conn.cursor().execute(RESCATAR)
        eventos = conn.cursor().execute(RECLAMAR, (tamano,)).fetchall()
        if not eventos:
            return 0

        entregados: set[int] = set()
        fallidos: dict[int, str] = {}

        def acuse(error, id_evento):
            if error is None:
                entregados.add(id_evento)
            else:
                fallidos[id_evento] = str(error)[:200]

        try:
            for e in eventos:
                cuerpo = json.dumps({"id_evento": e.id_evento, "tabla": e.tabla, "id_registro": e.id_registro,
                                     "operacion": e.operacion})
                # La clave logica (tabla:id) decide la particion: los cambios de una misma fila conservan su orden.
                productor.produce(kafka_cfg.TOPICO, key=f"{e.tabla}:{e.id_registro}".encode(), value=cuerpo.encode(),
                                  on_delivery=lambda err, _msg, i=e.id_evento: acuse(err, i))
            productor.flush(15)
        except (KafkaException, BufferError) as exc:
            for e in eventos:
                fallidos.setdefault(e.id_evento, type(exc).__name__)

        for e in eventos:
            if e.id_evento in entregados:
                conn.cursor().execute(
                    "UPDATE dbo.cola_replicacion SET estado = 'PUBLICADO', fecha_publicacion = SYSUTCDATETIME(), "
                    "detalle_error = NULL, "
                    "supabase_ok = CASE WHEN tabla = 'auditoria' THEN 1 ELSE supabase_ok END "   # auditoria no va a Supabase
                    "WHERE id_evento = ? AND estado = 'PROCESANDO'", (e.id_evento,))
            else:
                # Kafka no disponible: espera SIN gastar intentos, el evento nunca se pierde.
                conn.cursor().execute(
                    "UPDATE dbo.cola_replicacion SET estado = 'PENDIENTE', intentos = CASE WHEN intentos > 0 THEN intentos - 1 ELSE 0 END, "
                    "detalle_error = ?, proximo_intento = DATEADD(SECOND, ?, SYSUTCDATETIME()) "
                    "WHERE id_evento = ? AND estado = 'PROCESANDO'",
                    (("Kafka no disponible: " + fallidos.get(e.id_evento, "sin confirmacion"))[:300], _espera(1), e.id_evento))
        if fallidos:
            log.warning("Kafka no confirmo %s de %s eventos; se reintentan", len(fallidos), len(eventos))
        return len(eventos)
