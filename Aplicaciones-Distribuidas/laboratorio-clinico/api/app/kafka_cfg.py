"""Configuracion comun de Kafka para el publicador y los consumidores."""
import os

TOPICO = os.environ.get("KAFKA_TOPICO", "lab.cambios")
TOPICO_DLQ = os.environ.get("KAFKA_TOPICO_DLQ", "lab.cambios.dlq")
DESTINOS = ("supabase", "mongo")


def base() -> dict:
    return {"bootstrap.servers": os.environ.get("KAFKA_BOOTSTRAP", "kafka:9092"),
            "client.id": os.environ.get("INSTANCE_NAME", "replicacion")}


def grupo(destino: str) -> str:
    """Un grupo de consumidores por destino: cada base recibe TODOS los eventos, a su ritmo y sin estorbar a la otra."""
    return f"replicador-{destino}"
