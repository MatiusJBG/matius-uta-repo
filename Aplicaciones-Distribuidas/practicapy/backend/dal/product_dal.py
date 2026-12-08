from typing import Optional
import pyodbc

from dal.database import Database
from exceptions import (
    DatabaseConflictError,
    DatabaseConnectionError,
    DatabaseDataError,
    DatabaseInternalError,
)
from models.product import Product


class ProductDAL:

    def __init__(self, database: Database):
        self._database = database

    def _handle_pyodbc_error(self, e: Exception) -> None:
        if isinstance(e, pyodbc.OperationalError):
            raise DatabaseConnectionError(
                "No se pudo conectar al servidor de base de datos. Verifica que el servicio esté activo."
            ) from e
        elif isinstance(e, pyodbc.IntegrityError):
            raise DatabaseConflictError(
                "Conflicto de integridad en base de datos. El registro ya existe o viola una restricción única."
            ) from e
        elif isinstance(e, pyodbc.DataError):
            raise DatabaseDataError(
                "Uno de los valores numéricos o de texto excede la capacidad de la columna en la base de datos."
            ) from e
        elif isinstance(e, pyodbc.Error):
            raise DatabaseInternalError(
                f"Error en la base de datos: {str(e)}"
            ) from e
        raise e

    def get_all(self) -> list[Product]:
        query = (
            "select ID as id, NOMBRE as name, PRECIO as price, STOCK as stock "
            "from products_vw"
        )
        try:
            conn = self._database.get_connection()
            try:
                cursor = conn.cursor()
                cursor.execute(query)
                rows = cursor.fetchall()
                cursor.close()
                return [
                    Product(id=row.id, name=row.name, price=row.price, stock=row.stock)
                    for row in rows
                ]
            finally:
                conn.close()
        except Exception as e:
            self._handle_pyodbc_error(e)

    def get_by_id(self, product_id: int) -> Optional[Product]:
        query = (
            "select ID as id, NOMBRE as name, STOCK as stock, PRECIO as price "
            "from products_vw where ID = ?"
        )
        try:
            conn = self._database.get_connection()
            try:
                cursor = conn.cursor()
                cursor.execute(query, product_id)
                row = cursor.fetchone()
                cursor.close()
                if row is None:
                    return None
                return Product(id=row.id, name=row.name, price=row.price, stock=row.stock)
            finally:
                conn.close()
        except Exception as e:
            self._handle_pyodbc_error(e)

    def create(self, name: str, price: float, stock: int) -> None:
        try:
            conn = self._database.get_connection()
            try:
                cursor = conn.cursor()
                cursor.execute("Exec products_insert_sp ?, ?, ?", name, price, stock)
                conn.commit()
                cursor.close()
            finally:
                conn.close()
        except Exception as e:
            self._handle_pyodbc_error(e)
