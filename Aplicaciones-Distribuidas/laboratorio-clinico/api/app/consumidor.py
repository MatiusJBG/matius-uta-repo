"""Consumidor Kafka: aplica los eventos del topico a UN destino (Supabase o MongoDB).

Cada destino tiene su propio grupo de consumidores (replicador-supabase y replicador-mongo), por lo que:
  - los dos reciben todos los eventos, cada uno a su ritmo,
  - si un destino esta caido, el otro sigue (Kafka retiene los eventos y el grupo retoma donde se quedo),
  - dentro de un grupo, las particiones se reparten entre los consumidores de las dos VMs.
El desplazamiento (offset) se confirma solo despues de aplicar el lote y de anotar el avance en la cola de
Azure SQL. Si algo falla por infraestructura, se vuelve atras y se reintenta: nada se pierde, nada se aplica a medias.
Un evento que falla por culpa del dato, tras unos reintentos, va al topico de mensajes fallidos (DLQ) y se marca ERROR.
"""
import json
import logging
import os
import time

from confluent_kafka import Consumer, KafkaError, Producer, TopicPartition

from . import kafka_cfg, pg
from .db import conexion
from .replicador import (INFRA, SOLICITUDES_AFECTADAS, _a_mongo_auditoria, _a_mongo_solicitud, _a_supabase, _mongo)
from .db import fetch_all

log = logging.getLogger("consumidor")

ACUSE = ("UPDATE dbo.cola_replicacion SET {mio} = 1, "
         "estado = CASE WHEN {otro} = 1 AND estado IN ('PROCESANDO','PUBLICADO') THEN 'OK' ELSE estado END, "
         "fecha_proceso = CASE WHEN {otro} = 1 THEN SYSUTCDATETIME() ELSE fecha_proceso END "
         "WHERE id_evento IN ({marcas}) AND estado <> 'ERROR'")
FALLO = "UPDATE dbo.cola_replicacion SET estado = 'ERROR', detalle_error = ? WHERE id_evento = ?"
REINTENTOS_DATO = 3


class Consumidor:
    def __init__(self, destino: str):
        assert destino in kafka_cfg.DESTINOS
        self.destino = destino
        self.consumidor = Consumer({
            **kafka_cfg.base(), "group.id": kafka_cfg.grupo(destino), "enable.auto.commit": False,
            "auto.offset.reset": "earliest", "session.timeout.ms": 10000,
            # Un evento de un catalogo (tipo_examen, medico...) obliga a reconstruir muchos documentos de Mongo: un lote puede
            # tardar minutos. Si superara este plazo, Kafka expulsaria al consumidor del grupo y reasignaria sus particiones.
            "max.poll.interval.ms": 900000})
        self.dlq = Producer({**kafka_cfg.base(), "acks": "all", "message.timeout.ms": 8000})
        self.activo = True

    # ------------------------------------------------------------ aplicacion al destino
    def _conexion_pg(self):
        """Conexion persistente a Supabase: abrir una nueva por lote cuesta varios viajes de red (TLS) hasta el pooler."""
        if getattr(self, "_pg", None) is None or self._pg.closed:
            self._pg = pg.conectar()     # si Supabase esta caido lanza OperationalError (infra) y se reintenta todo
        return self._pg

    def _cerrar_pg(self):
        try:
            if getattr(self, "_pg", None) is not None:
                self._pg.close()
        except psycopg.Error:
            pass
        self._pg = None

    def _aplicar_supabase(self, claves: set[tuple[str, int]]) -> dict:
        errores = {}
        pendientes = [(t, i) for t, i in claves if t != "auditoria"]      # la auditoria vive solo en MongoDB
        conn_pg = self._conexion_pg()
        try:
            # Modo pipeline: las sentencias de todo el lote viajan juntas (un solo viaje de ida y vuelta hasta Supabase)
            # en vez de esperar la respuesta de cada una. Los upserts son idempotentes, asi que repetirlos es seguro.
            with conn_pg.pipeline():
                for tabla, id_registro in pendientes:
                    _a_supabase(tabla, id_registro, conn_pg)
            return errores
        except INFRA:
            self._cerrar_pg()
            raise
        except psycopg.Error:
            pass                         # algo del lote fallo por el dato: se repite una por una para aislar la fila culpable
        for tabla, id_registro in pendientes:
            self._con_reintentos(lambda t=tabla, i=id_registro: _a_supabase(t, i, conn_pg), (tabla, id_registro), errores)
        return errores

    def _aplicar_mongo(self, claves: set[tuple[str, int]]) -> dict:
        errores = {}
        db = _mongo()
        solicitudes: dict[int, tuple[str, int]] = {}
        for tabla, id_registro in claves:
            if tabla == "auditoria":
                self._con_reintentos(lambda i=id_registro: _a_mongo_auditoria(i, db), (tabla, id_registro), errores)
                continue
            try:
                for fila in fetch_all(SOLICITUDES_AFECTADAS[tabla], (id_registro,)):
                    solicitudes.setdefault(fila["id_solicitud"], (tabla, id_registro))
            except INFRA:
                raise
            except Exception as exc:  # noqa: BLE001
                errores[(tabla, id_registro)] = f"{type(exc).__name__}: {exc}"
        for id_solicitud, origen in solicitudes.items():   # un documento se reconstruye una sola vez por lote
            self._con_reintentos(lambda i=id_solicitud: _a_mongo_solicitud(i, db), origen, errores)
        return errores

    def _con_reintentos(self, accion, clave, errores):
        for intento in range(REINTENTOS_DATO):
            try:
                accion()
                return
            except INFRA:
                raise
            except Exception as exc:  # noqa: BLE001 - error del dato, no de la infraestructura
                if intento == REINTENTOS_DATO - 1:
                    log.exception("Error aplicando %s a %s", clave, self.destino)
                    errores[clave] = f"{type(exc).__name__}: {exc}"
                else:
                    time.sleep(0.3 * (intento + 1))

    # ------------------------------------------------------------ lote
    def procesar(self, mensajes) -> None:
        eventos = []
        primeros: dict[int, int] = {}           # particion -> primer offset del lote (para volver atras)
        for m in mensajes:
            primeros.setdefault(m.partition(), m.offset())
            eventos.append(json.loads(m.value()))
        claves = {(e["tabla"], e["id_registro"]) for e in eventos}
        try:
            errores = self._aplicar_supabase(claves) if self.destino == "supabase" else self._aplicar_mongo(claves)
            self._anotar(eventos, errores)
        except INFRA as exc:
            log.warning("Destino u origen no disponible (%s): se reintenta el lote", type(exc).__name__)
            self._cerrar_pg()            # la conexion persistente pudo quedar rota: la proxima vuelta abre otra
            self._volver_atras(primeros)
            time.sleep(float(os.environ.get("REPL_BACKOFF_SEGUNDOS", "3")))
            return
        self.consumidor.commit(asynchronous=False)

    def _anotar(self, eventos, errores):
        """Anota en la cola de Azure SQL que este destino ya recibio los eventos (para el monitoreo)."""
        malos = [e for e in eventos if (e["tabla"], e["id_registro"]) in errores]
        buenos = [e["id_evento"] for e in eventos if (e["tabla"], e["id_registro"]) not in errores]
        for e in malos:
            self.dlq.produce(kafka_cfg.TOPICO_DLQ, key=f"{e['tabla']}:{e['id_registro']}".encode(),
                             value=json.dumps({**e, "destino": self.destino,
                                               "error": errores[(e["tabla"], e["id_registro"])]}).encode())
        self.dlq.flush(10)
        mio, otro = ("supabase_ok", "mongo_ok") if self.destino == "supabase" else ("mongo_ok", "supabase_ok")
        with conexion() as conn:
            for i in range(0, len(buenos), 100):
                trozo = buenos[i:i + 100]
                conn.cursor().execute(ACUSE.format(mio=mio, otro=otro, marcas=",".join("?" * len(trozo))), trozo)
            for e in malos:
                conn.cursor().execute(FALLO, (f"{self.destino}: {errores[(e['tabla'], e['id_registro'])]}"[:300], e["id_evento"]))

    def _volver_atras(self, primeros: dict[int, int]) -> None:
        for particion, offset in primeros.items():
            self.consumidor.seek(TopicPartition(kafka_cfg.TOPICO, particion, offset))

    # ------------------------------------------------------------ bucle
    def ejecutar(self) -> None:
        self.consumidor.subscribe([kafka_cfg.TOPICO])
        log.info("Consumidor de %s iniciado (grupo %s)", self.destino, kafka_cfg.grupo(self.destino))
        try:
            while self.activo:
                mensajes = self.consumidor.consume(100, 1.0)
                utiles = []
                for m in mensajes:
                    if m.error():
                        if m.error().code() != KafkaError._PARTITION_EOF:
                            log.warning("Kafka: %s", m.error())
                        continue
                    utiles.append(m)
                if utiles:
                    try:
                        self.procesar(utiles)
                    except Exception:  # noqa: BLE001 - nunca tumbar el proceso: se vuelve atras y se reintenta
                        log.exception("Fallo inesperado procesando el lote")
                        self._volver_atras({m.partition(): m.offset() for m in reversed(utiles)})
                        time.sleep(3)
        finally:
            self.consumidor.close()
            log.info("Consumidor de %s detenido", self.destino)
