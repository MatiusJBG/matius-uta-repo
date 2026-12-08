class Config:
    # Datos de conexión
    DRIVER = "{ODBC Driver 17 for SQL Server}"
    SERVER = r"(localdb)\MSSQLLocalDB"
    DATABASE = "AppDistribuidas_2026_DB"
    UID = "sa"
    PWD = "admin"

    # Configuración del servidor HTTP
    HOST = "0.0.0.0"
    PORT = 5000
    DEBUG = True

    @classmethod
    def connection_string(cls) -> str:
        return (
            f"DRIVER={cls.DRIVER};"
            f"SERVER={cls.SERVER};"
            f"DATABASE={cls.DATABASE};"
            f"UID={cls.UID};"
            f"PWD={cls.PWD};"
            "TrustServerCertificate=yes;"
        )
