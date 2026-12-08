/* =====================================================================
   Replicacion: triggers que anotan "que fila cambio" en dbo.cola_replicacion.
   Ejecutar DESPUES de 01 y 02 y ANTES de 03 (asi los datos de prueba tambien se replican).
   Cada trigger registra solo (tabla, clave, operacion). El replicador vuelve a leer el estado
   ACTUAL de la fila, por eso repetir o reordenar eventos es inofensivo.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

DECLARE @t TABLE (tabla SYSNAME, pk SYSNAME);
INSERT INTO @t VALUES
 ('paciente','id_paciente'), ('medico','id_medico'), ('tipo_examen','id_tipo_examen'), ('franja','id_franja'),
 ('cita','id_cita'), ('solicitud','id_solicitud'), ('detalle_solicitud','id_detalle'),
 ('resultado','id_resultado'), ('observacion','id_observacion'), ('tratamiento','id_tratamiento'),
 ('pago','id_pago'), ('auditoria','id_auditoria');

DECLARE @tabla SYSNAME, @pk SYSNAME, @sql NVARCHAR(MAX);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR SELECT tabla, pk FROM @t;
OPEN c;
FETCH NEXT FROM c INTO @tabla, @pk;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'CREATE OR ALTER TRIGGER dbo.trg_repl_' + @tabla + N' ON dbo.' + QUOTENAME(@tabla) + N'
AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.cola_replicacion (tabla, id_registro, operacion)
    SELECT ''' + @tabla + N''', i.' + QUOTENAME(@pk) + N', ''U'' FROM inserted i
    UNION ALL
    SELECT ''' + @tabla + N''', d.' + QUOTENAME(@pk) + N', ''D'' FROM deleted d
    WHERE NOT EXISTS (SELECT 1 FROM inserted i2 WHERE i2.' + QUOTENAME(@pk) + N' = d.' + QUOTENAME(@pk) + N');
END';
    EXEC sys.sp_executesql @sql;
    FETCH NEXT FROM c INTO @tabla, @pk;
END
CLOSE c;
DEALLOCATE c;
GO

/* Carga inicial: encola todas las filas existentes (para poblar Supabase y Atlas por primera vez). */
CREATE OR ALTER PROCEDURE dbo.sp_encolar_carga_inicial
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.cola_replicacion (tabla, id_registro, operacion)
    SELECT 'paciente', id_paciente, 'U' FROM dbo.paciente UNION ALL
    SELECT 'medico', id_medico, 'U' FROM dbo.medico UNION ALL
    SELECT 'tipo_examen', id_tipo_examen, 'U' FROM dbo.tipo_examen UNION ALL
    SELECT 'franja', id_franja, 'U' FROM dbo.franja UNION ALL
    SELECT 'cita', id_cita, 'U' FROM dbo.cita UNION ALL
    SELECT 'solicitud', id_solicitud, 'U' FROM dbo.solicitud UNION ALL
    SELECT 'detalle_solicitud', id_detalle, 'U' FROM dbo.detalle_solicitud UNION ALL
    SELECT 'resultado', id_resultado, 'U' FROM dbo.resultado UNION ALL
    SELECT 'observacion', id_observacion, 'U' FROM dbo.observacion UNION ALL
    SELECT 'tratamiento', id_tratamiento, 'U' FROM dbo.tratamiento UNION ALL
    SELECT 'pago', id_pago, 'U' FROM dbo.pago UNION ALL
    SELECT 'auditoria', id_auditoria, 'U' FROM dbo.auditoria;
END;
GO
