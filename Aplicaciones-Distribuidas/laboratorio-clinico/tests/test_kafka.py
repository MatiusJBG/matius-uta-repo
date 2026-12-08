"""La replicacion viaja por Apache Kafka: los cambios aparecen en el topico y cada destino los consume con su propio grupo."""
import json
import os
import time
import uuid

from confluent_kafka import Consumer, TopicPartition

from conftest import esperar, nuevo_paciente, reservar_para

BOOTSTRAP = os.environ.get("TEST_KAFKA", "127.0.0.1:9094")
TOPICO = "lab.cambios"


def _consumidor(grupo):
    return Consumer({"bootstrap.servers": BOOTSTRAP, "group.id": grupo, "auto.offset.reset": "earliest",
                     "enable.auto.commit": False})


def _eventos_de(tabla, id_registro, segundos=20):
    """Lee el topico desde el principio con un grupo nuevo y devuelve los eventos de esa fila."""
    c = _consumidor(f"prueba-{uuid.uuid4()}")
    c.subscribe([TOPICO])
    encontrados, fin = [], time.time() + segundos
    try:
        while time.time() < fin and not encontrados:
            for m in c.consume(200, 1.0):
                if not m.error():
                    e = json.loads(m.value())
                    if e["tabla"] == tabla and e["id_registro"] == id_registro:
                        encontrados.append((m, e))
    finally:
        c.close()
    return encontrados


def _atraso(grupo):
    c = _consumidor(grupo)
    try:
        particiones = [TopicPartition(TOPICO, p) for p in range(4)]
        total = 0
        for tp, committed in zip(particiones, c.committed(particiones, timeout=10)):
            _, alto = c.get_watermark_offsets(tp, timeout=10)
            total += alto - (committed.offset if committed.offset >= 0 else 0)
        return total
    finally:
        c.close()


def test_un_cambio_se_publica_en_el_topico_con_clave_tabla_y_fila(medico1):
    sol = reservar_para(nuevo_paciente(), medico1["id_medico"])
    eventos = _eventos_de("solicitud", sol["id_solicitud"])
    assert eventos, "el evento no aparecio en el topico"
    mensaje, evento = eventos[0]
    assert mensaje.key().decode() == f"solicitud:{sol['id_solicitud']}"   # misma fila, misma particion: orden garantizado
    assert evento["operacion"] == "U"
    assert evento["id_evento"] > 0


def test_los_cambios_de_una_misma_fila_van_a_la_misma_particion(medico1):
    pac = nuevo_paciente()
    sol = reservar_para(pac, medico1["id_medico"])
    esperar(lambda: len(_eventos_de("cita", sol["id_cita"], segundos=5)) >= 1)
    eventos = _eventos_de("cita", sol["id_cita"])
    assert len({m.partition() for m, _ in eventos}) == 1


def test_cada_destino_tiene_su_grupo_y_ambos_quedan_al_dia(medico1):
    reservar_para(nuevo_paciente(), medico1["id_medico"])
    for grupo in ("replicador-supabase", "replicador-mongo"):
        esperar(lambda g=grupo: _atraso(g) == 0, segundos=40, paso=2)
