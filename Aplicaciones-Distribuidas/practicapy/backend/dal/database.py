import pyodbc

class Database:

    def __init__(self, connection_string: str):
        self._connection_string = connection_string

    def get_connection(self) -> pyodbc.Connection:
        return pyodbc.connect(self._connection_string)

