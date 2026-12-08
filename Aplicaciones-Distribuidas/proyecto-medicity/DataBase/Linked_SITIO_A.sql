EXEC sp_addlinkedserver
    @server = N'PRACTICA_B',
    @srvproduct = N'',
    @provider = N'MSOLEDBSQL',
    @datasrc = N'26.230.129.171,1441',
    @provstr = N'ecrypt=yes;trustservercertificate=yes'
GO

EXEC sp_addlinkedsrvlogin
	@rmtsrvname = 'PRACTICA_B',
	@useself = 'false',
	@rmtuser = 'sa',
	@rmtpassword = 'root'
GO
