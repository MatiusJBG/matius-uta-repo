EXEC sp_addlinkedserver
    @server = 'PRACTICA_A',
    @srvproduct = '',
    @provider = 'SQLNCLI',
    @datasrc = '26.223.163.173,1440',
    @provstr = 'encrypt=yes;trustservercertificate=yes'
GO

EXEC sp_addlinkedsrvlogin
    @rmtsrvname = 'PRACTICA_A',
    @useself = 'false',
    @rmtuser = 'sa',
    @rmtpassword = 'admin'
GO
