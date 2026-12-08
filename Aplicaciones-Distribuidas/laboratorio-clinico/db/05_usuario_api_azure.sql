/* =====================================================================
   Usuario de la API en AZURE SQL Database. Es un usuario CONTENIDO en la base (no hay login en master):
   solo existe dentro de AppDistribuidas_2026_DB y solo puede leer, escribir y ejecutar procedimientos.
   La contrasena llega como variable de sqlcmd: $(API_PASSWORD)
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
GO
IF USER_ID('lab_api') IS NULL
    CREATE USER lab_api WITH PASSWORD = '$(API_PASSWORD)';
ELSE
    ALTER USER lab_api WITH PASSWORD = '$(API_PASSWORD)';
GO
ALTER ROLE db_datareader ADD MEMBER lab_api;
ALTER ROLE db_datawriter ADD MEMBER lab_api;
GRANT EXECUTE TO lab_api;
GO
