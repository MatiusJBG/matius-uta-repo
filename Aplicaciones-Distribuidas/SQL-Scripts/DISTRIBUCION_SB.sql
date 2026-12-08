USE MEDICITY_B
-- SITIO A
-- LINKED SERVER
EXEC sp_dropserver 
    @server = 'LS_SITIO_A', 
    @droplogins = 'droplogins';

EXEC sp_addlinkedserver
	@server = 'LS_SITIO_A',
	@srvproduct = '',
	@provider = 'SQLNCLI',
	@datasrc = 'localhost,1440',
	@provstr = N'ecrypt=yes;trustservercertificate=yes'

EXEC sp_addlinkedsrvlogin
	@rmtsrvname = 'LS_SITIO_A',
	@useself = 'false',
	@rmtuser = 'sa',
	@rmtpassword = 'admin'

SELECT * FROM LS_SITIO_B.MEDICITY_B.dbo.CITA_MEDICA_SB;
SELECT * FROM LS_SITIO_B.MEDICITY_B.dbo.CIUDAD_SB;
SELECT * FROM LS_SITIO_B.MEDICITY_B.dbo.PACIENTE_SB;