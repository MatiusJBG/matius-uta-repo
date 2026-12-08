/* =====================================================================
   Usuario de la API para el SQL Server LOCAL (contenedor).
   Las APIs no usan la cuenta sa: se conectan con lab_api, que solo tiene
   permisos sobre la base lab_clinico. En Azure SQL el usuario se crea de
   otra forma (usuario contenido en la base), y eso se hara en el despliegue.
   La contrasena llega como variable de sqlcmd: $(API_PASSWORD)
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
GO
IF SUSER_ID('lab_api') IS NULL
    CREATE LOGIN lab_api WITH PASSWORD = '$(API_PASSWORD)';
GO
USE lab_clinico;
GO
IF USER_ID('lab_api') IS NULL
    CREATE USER lab_api FOR LOGIN lab_api;
GO
ALTER ROLE db_datareader ADD MEMBER lab_api;
ALTER ROLE db_datawriter ADD MEMBER lab_api;
GRANT EXECUTE TO lab_api;
GO
