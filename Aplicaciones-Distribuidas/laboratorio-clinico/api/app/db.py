"""Acceso a SQL Server / Azure SQL mediante pyodbc.

La configuracion llega por variables de entorno, de modo que la misma imagen
sirve en local (certificado autofirmado) y en Azure (certificado valido).

Las conexiones son de autocommit: las operaciones criticas viven en procedimientos
almacenados que manejan su propia transaccion, y los lotes de varias sentencias
declaran BEGIN TRY / BEGIN TRAN explicitamente.
"""
import datetime as dt
import decimal
import os
import queue
import random
import threading
import time
from contextlib import contextmanager

import pyodbc

# El pooling del administrador de ODBC NO funciona en esta imagen (unixODBC no lo tiene configurado): en Azure cada conexion
# nueva cuesta ~110 ms de login y TLS, frente a ~1 ms de una consulta sobre una conexion abierta. Por eso la aplicacion mantiene
# su propio pool (ver abajo). Se deja el de ODBC apagado para que no interfiera.
pyodbc.pooling = False


def _connection_string() -> str:
    trust = os.environ.get("DB_TRUST_SERVER_CERT", "no")
    return (
        "Driver={ODBC Driver 18 for SQL Server};"
        f"Server={os.environ['DB_HOST']},{os.environ.get('DB_PORT', '1433')};"
        f"Database={os.environ['DB_NAME']};"
        f"UID={os.environ['DB_USER']};PWD={os.environ['DB_PASSWORD']};"
        "Encrypt=yes;"
        f"TrustServerCertificate={trust};"
        "Connection Timeout=3;"
        # El driver reintenta la conexion por defecto (1 reintento cada 10 s). Eso hacia que una
        # base caida tardara mas de 12 s en responder error. Se desactiva para detectar la caida rapido.
        "ConnectRetryCount=0;"
    )


def get_connection() -> pyodbc.Connection:
    return pyodbc.connect(_connection_string(), autocommit=True, timeout=3)


REINTENTOS_INTERBLOQUEO = 3


def _es_interbloqueo(exc: pyodbc.Error) -> bool:
    # SQL Server elige una de las transacciones como "victima" (error 1205, SQLSTATE 40001) y la revierte entera.
    return "1205" in str(exc) or "40001" in str(exc)


def _espera(intento: int) -> None:
    time.sleep(0.03 * (intento + 1) + random.random() * 0.05)


class _Cursor:
    """Reintenta la sentencia si SQL Server la elige como victima de un interbloqueo.

    Es seguro porque toda sentencia de la API es atomica (autocommit, o un lote/procedimiento con su propia
    transaccion): si hubo interbloqueo, no quedo nada a medias. Bajo carga con replicacion, los interbloqueos
    ocasionales son normales y no deben llegarle al usuario como un error.
    """

    def __init__(self, cursor):
        self._c = cursor
        self._sql, self._params = None, ()

    def execute(self, sql, params=()):
        self._sql, self._params = sql, params
        self._ejecutar()
        return self

    def _ejecutar(self):
        for intento in range(REINTENTOS_INTERBLOQUEO + 1):
            try:
                self._c.execute(self._sql, self._params)
                return
            except pyodbc.Error as exc:
                if _es_interbloqueo(exc) and intento < REINTENTOS_INTERBLOQUEO:
                    _espera(intento)
                    continue
                raise

    def _leer(self, f):
        for intento in range(REINTENTOS_INTERBLOQUEO + 1):
            try:
                return f()
            except pyodbc.Error as exc:
                if _es_interbloqueo(exc) and intento < REINTENTOS_INTERBLOQUEO:
                    _espera(intento)
                    self._ejecutar()          # el interbloqueo llego al leer el resultado: se ejecuta de nuevo
                    continue
                raise

    def fetchone(self):
        return self._leer(self._c.fetchone)

    def fetchall(self):
        return self._leer(self._c.fetchall)

    @property
    def description(self):
        return self._c.description


class _Conexion:
    def __init__(self, conn):
        self._conn = conn

    def cursor(self):
        return _Cursor(self._conn.cursor())

    def close(self):
        self._conn.close()


# ------------------------------------------------------------------ pool de conexiones (uno por proceso de gunicorn)
# Cada hilo toma una conexion del pool, la usa y la devuelve. Si estaba inactiva mas de _REVALIDAR_TRAS segundos, o la
# peticion termino en error, se cierra; si estuvo inactiva mas de _REVALIDAR_TRAS se comprueba con un SELECT 1 antes de
# reutilizarla y, si falla, se descarta y se abre otra. Asi una caida de la base se detecta igual que antes (la conexion nueva falla) y las conexiones muertas nunca se reusan.
TAM_POOL = int(os.environ.get("DB_POOL", "8"))
_REVALIDAR_TRAS = 2       # segundos de inactividad tras los cuales se comprueba la conexion (tras reiniciar la base, las del pool estan muertas)
_VIDA_MAXIMA = 600        # segundos: se renuevan para no acumular conexiones viejas
_TIEMPO_CONSULTA = 6      # segundos: una conexion muerta (red cortada) se detecta en este plazo y no cuelga la peticion
_pool: "queue.LifoQueue[_Pooled]" = queue.LifoQueue()


class _Pooled:
    __slots__ = ("conn", "creada", "uso")

    def __init__(self, conn):
        self.conn = conn
        self.creada = self.uso = time.monotonic()


def _cerrar_en_segundo_plano(p: "_Pooled") -> None:
    """Cerrar una conexion cuyo servidor no responde puede bloquear al hilo (hasta ~20 s): se hace aparte, sin hacer esperar a nadie."""
    threading.Thread(target=_cerrar, args=(p,), daemon=True, name="cierre-bd").start()


def _vaciar_pool() -> None:
    """Una conexion muerta suele significar que TODAS las del pool lo estan (la base se reinicio o la red se corto)."""
    while True:
        try:
            _cerrar_en_segundo_plano(_pool.get_nowait())
        except queue.Empty:
            return


def _cerrar(p: "_Pooled") -> None:
    try:
        p.conn.close()
    except pyodbc.Error:
        pass


def _tomar() -> "_Pooled | None":
    while True:
        try:
            p = _pool.get_nowait()
        except queue.Empty:
            return None
        ahora = time.monotonic()
        if ahora - p.creada > _VIDA_MAXIMA:
            _cerrar(p)
            continue
        if ahora - p.uso > _REVALIDAR_TRAS:
            try:
                p.conn.cursor().execute("SELECT 1").fetchone()
            except pyodbc.Error:
                _cerrar(p)
                continue
        return p


# ------------------------------------------------------------------ cortacircuitos
# Si la base no responde, cada peticion esperaria el plazo completo (3 s para conectar, 6 s para consultar). Tras detectar una
# caida el circuito se ABRE: las peticiones fallan de inmediato (la API responde 503 de contingencia al instante) y una tarea en
# segundo plano (el "vigilante") comprueba cada pocos segundos si la base volvio y cierra el circuito. Ninguna peticion de un
# usuario espera la comprobacion. Solo abren el circuito los errores de conexion o de tiempo agotado: un error de negocio, un
# interbloqueo o un fallo de consulta nunca lo abren.
_INTERVALO_VIGILANTE = 2.0
_abierto = False
_vigilando = False
_cerrojo = threading.Lock()
_alCerrar: list = []          # funciones que se avisan cuando el circuito se cierra (fuente.py reinicia su estado)


def _es_fallo_de_conexion(exc: pyodbc.Error) -> bool:
    estado = str(exc.args[0]) if exc.args else ""
    texto = str(exc)
    return (isinstance(exc, pyodbc.InterfaceError) or estado.startswith("08") or estado in ("HYT00", "HYT01")
            or "(40613)" in texto or "(40197)" in texto)           # Azure SQL: base no disponible / en conmutacion


def circuito_abierto() -> bool:
    return _abierto


def _vigilar() -> None:
    global _vigilando
    try:
        while _abierto:
            time.sleep(_INTERVALO_VIGILANTE)
            try:
                conn = get_connection()
                try:
                    conn.cursor().execute("SELECT 1").fetchone()
                finally:
                    conn.close()
            except pyodbc.Error:
                continue
            cerrar_circuito()
    finally:
        _vigilando = False


def abrir_circuito() -> None:
    global _abierto, _vigilando
    with _cerrojo:
        _abierto = True
        if not _vigilando:
            _vigilando = True
            threading.Thread(target=_vigilar, daemon=True, name="vigilante-bd").start()


_abrir_circuito = abrir_circuito


def cerrar_circuito() -> None:
    global _abierto
    if _abierto:
        _abierto = False
        for f in _alCerrar:
            f()


def _comprobar_circuito() -> None:
    if _abierto:
        raise pyodbc.OperationalError("08001", "Circuito abierto: la base de datos no responde")


@contextmanager
def conexion():
    _comprobar_circuito()
    p = _tomar()
    if p is None:
        try:
            conn = get_connection()
        except pyodbc.Error as exc:
            if _es_fallo_de_conexion(exc):
                _abrir_circuito()
            raise
        conn.timeout = _TIEMPO_CONSULTA
        p = _Pooled(conn)
    ok = False
    try:
        yield _Conexion(p.conn)
        ok = True
    except pyodbc.Error as exc:
        if _es_fallo_de_conexion(exc):
            _abrir_circuito()
            _vaciar_pool()
        raise
    finally:
        # Tras un error la conexion se CIERRA en vez de reutilizarse: asi nunca se hereda una transaccion abierta ni un estado raro.
        if ok and _pool.qsize() < TAM_POOL:
            p.uso = time.monotonic()
            _pool.put(p)
        else:
            _cerrar_en_segundo_plano(p)


def _valor(v):
    # JSON no tiene Decimal ni fechas: se convierten a tipos simples.
    if isinstance(v, decimal.Decimal):
        return float(v)
    if isinstance(v, (dt.datetime, dt.date)):
        return v.isoformat()
    return v


def _filas(cursor):
    columnas = [c[0] for c in cursor.description]
    return [{col: _valor(val) for col, val in zip(columnas, fila)} for fila in cursor.fetchall()]


def fetch_all(sql: str, params: tuple = ()) -> list[dict]:
    with conexion() as conn:
        return _filas(conn.cursor().execute(sql, params))


def fetch_one(sql: str, params: tuple = ()) -> dict | None:
    filas = fetch_all(sql, params)
    return filas[0] if filas else None
