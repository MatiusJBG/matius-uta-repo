class AppException(Exception):
    """Excepción base para la aplicación."""

    def __init__(self, message: str, status_code: int = 500):
        super().__init__(message)
        self.message = message
        self.status_code = status_code


class ValidationError(AppException):
    """Excepción para errores de validación de entrada."""

    def __init__(self, message: str):
        super().__init__(message, status_code=400)


class NotFoundError(AppException):
    """Excepción para recursos no encontrados."""

    def __init__(self, message: str = "Recurso no encontrado"):
        super().__init__(message, status_code=404)


class DatabaseConnectionError(AppException):
    """Excepción para fallos de conexión a la base de datos."""

    def __init__(self, message: str = "El servicio de base de datos no está disponible."):
        super().__init__(message, status_code=503)


class DatabaseConflictError(AppException):
    """Excepción para violaciones de unicidad o restricciones de integridad."""

    def __init__(self, message: str = "Conflicto con los datos existentes en la base de datos."):
        super().__init__(message, status_code=409)


class DatabaseDataError(AppException):
    """Excepción para datos que exceden los límites o tipos de la base de datos."""

    def __init__(self, message: str = "Los valores proporcionados exceden los límites permitidos por la base de datos."):
        super().__init__(message, status_code=422)


class DatabaseInternalError(AppException):
    """Excepción para errores internos o de ejecución en la base de datos."""

    def __init__(self, message: str = "Ocurrió un error en el motor de base de datos."):
        super().__init__(message, status_code=500)
