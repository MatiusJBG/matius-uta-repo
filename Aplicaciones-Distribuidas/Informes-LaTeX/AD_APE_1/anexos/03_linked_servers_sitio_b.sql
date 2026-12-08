-- =====================================================================
-- 3. CONFIGURACIÓN DE SERVIDORES VINCULADOS (LINKED SERVERS)
--    SITIO B (PUERTO 1441)
-- =====================================================================

-- 1. Enlace hacia el Sitio A (Puerto 1450)
EXEC sp_addlinkedserver
    @server = 'PRACTICA_A',
    @srvproduct = '',
    @provider = 'MSOLEDBSQL',
    @datasrc = '127.0.0.1,1450',
    @provstr = 'encrypt=yes;trustservercertificate=yes'
GO

EXEC sp_addlinkedsrvlogin
    @rmtsrvname = 'PRACTICA_A',
    @useself = 'false',
    @rmtuser = 'sa',
    @rmtpassword = 'Admin12345!'
GO

-- 2. Enlace hacia el Sitio C (Puerto 1442)
EXEC sp_addlinkedserver
    @server = 'PRACTICA_C',
    @srvproduct = '',
    @provider = 'MSOLEDBSQL',
    @datasrc = '127.0.0.1,1442',
    @provstr = 'encrypt=yes;trustservercertificate=yes'
GO

EXEC sp_addlinkedsrvlogin
    @rmtsrvname = 'PRACTICA_C',
    @useself = 'false',
    @rmtuser = 'sa',
    @rmtpassword = 'Admin12345!'
GO
