/* =====================================================================
   Laboratorio clinico distribuido - Fase II
   04_consultas.sql: consultas que evidencian el funcionamiento.
   Ejecutar DESPUES de 01, 02 y 03, con sqlcmd -I.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO

PRINT '--- 1. Primeras 8 franjas libres ---';
SELECT TOP (8) f.id_franja, f.inicio, f.fin
FROM dbo.franja f
WHERE f.activa = 1
  AND NOT EXISTS (SELECT 1 FROM dbo.cita c WHERE c.id_franja = f.id_franja AND c.estado <> 'CANCELADA')
ORDER BY f.inicio;
GO

PRINT '--- 2. Citas con paciente, medico tratante y estado ---';
SELECT c.id_cita, f.inicio, c.estado AS estado_cita,
       p.cedula, CONCAT(p.nombres, ' ', p.apellidos) AS paciente,
       CONCAT(m.nombres, ' ', m.apellidos) AS medico_tratante,
       s.codigo AS solicitud, s.estado AS estado_solicitud, s.total
FROM dbo.cita c
JOIN dbo.franja f    ON f.id_franja = c.id_franja
JOIN dbo.paciente p  ON p.id_paciente = c.id_paciente
JOIN dbo.solicitud s ON s.id_cita = c.id_cita
JOIN dbo.medico m    ON m.id_medico = s.id_medico
ORDER BY f.inicio;
GO

PRINT '--- 3. Pagos por solicitud (incluye rechazados y pendientes) ---';
SELECT s.codigo AS solicitud, pg.id_pago, pg.monto, pg.estado, pg.referencia_externa, pg.motivo_rechazo
FROM dbo.pago pg
JOIN dbo.solicitud s ON s.id_solicitud = pg.id_solicitud
ORDER BY s.id_solicitud, pg.id_pago;
GO

PRINT '--- 4. Resultados liberados al paciente (solo con pago aprobado) ---';
SELECT codigo_solicitud, id_paciente, examen, valor_numerico, valor_texto, unidad,
       valor_referencia_min AS ref_min, valor_referencia_max AS ref_max, fuera_de_rango
FROM dbo.v_resultado_liberado
ORDER BY id_solicitud, examen;
GO

PRINT '--- 5. Resultados registrados pero NO liberados (pago sin aprobar) ---';
SELECT s.codigo AS solicitud, te.nombre AS examen, r.valor_numerico, r.valor_texto
FROM dbo.resultado r
JOIN dbo.detalle_solicitud d ON d.id_detalle = r.id_detalle
JOIN dbo.solicitud s         ON s.id_solicitud = d.id_solicitud
JOIN dbo.tipo_examen te      ON te.id_tipo_examen = d.id_tipo_examen
WHERE NOT EXISTS (SELECT 1 FROM dbo.pago p WHERE p.id_solicitud = s.id_solicitud AND p.estado = 'APROBADO');
GO

PRINT '--- 6. Resultados fuera de rango, para el medico ---';
SELECT s.codigo AS solicitud, CONCAT(m.nombres, ' ', m.apellidos) AS medico,
       te.nombre AS examen, r.valor_numerico, te.unidad, te.valor_referencia_min, te.valor_referencia_max
FROM dbo.resultado r
JOIN dbo.detalle_solicitud d ON d.id_detalle = r.id_detalle
JOIN dbo.solicitud s         ON s.id_solicitud = d.id_solicitud
JOIN dbo.medico m            ON m.id_medico = s.id_medico
JOIN dbo.tipo_examen te      ON te.id_tipo_examen = d.id_tipo_examen
WHERE r.fuera_de_rango = 1;
GO

PRINT '--- 7. Estado de cada solicitud con avance de resultados ---';
SELECT s.codigo, s.estado,
       (SELECT COUNT(*) FROM dbo.detalle_solicitud d WHERE d.id_solicitud = s.id_solicitud) AS examenes,
       (SELECT COUNT(*) FROM dbo.resultado r JOIN dbo.detalle_solicitud d ON d.id_detalle = r.id_detalle
         WHERE d.id_solicitud = s.id_solicitud) AS con_resultado
FROM dbo.solicitud s
ORDER BY s.id_solicitud;
GO

PRINT '--- 8. Tratamientos y observaciones del medico ---';
SELECT s.codigo AS solicitud, t.diagnostico, t.indicaciones, t.fecha_inicio, t.fecha_fin, t.estado
FROM dbo.tratamiento t JOIN dbo.solicitud s ON s.id_solicitud = t.id_solicitud;
SELECT s.codigo AS solicitud, o.fecha, o.texto
FROM dbo.observacion o JOIN dbo.solicitud s ON s.id_solicitud = o.id_solicitud;
GO

PRINT '--- 9. Resumen administrativo: citas y pagos por dia (base del reporte PDF) ---';
SELECT CAST(f.inicio AS DATE) AS dia,
       COUNT(DISTINCT c.id_cita) AS citas,
       SUM(CASE WHEN pg.estado = 'APROBADO'  THEN pg.monto ELSE 0 END) AS ingresos_aprobados,
       SUM(CASE WHEN pg.estado = 'RECHAZADO' THEN 1 ELSE 0 END)       AS pagos_rechazados
FROM dbo.cita c
JOIN dbo.franja f    ON f.id_franja = c.id_franja
JOIN dbo.solicitud s ON s.id_cita = c.id_cita
LEFT JOIN dbo.pago pg ON pg.id_solicitud = s.id_solicitud
WHERE c.estado <> 'CANCELADA'
GROUP BY CAST(f.inicio AS DATE)
ORDER BY dia;
GO

PRINT '--- 10. Permisos efectivos por rol ---';
SELECT r.nombre AS rol, COUNT(*) AS permisos, STRING_AGG(p.codigo, ', ') AS codigos
FROM dbo.rol r
JOIN dbo.rol_permiso rp ON rp.id_rol = r.id_rol
JOIN dbo.permiso p      ON p.id_permiso = rp.id_permiso
GROUP BY r.nombre
ORDER BY r.nombre;
GO

PRINT '--- 11. Cola de correos pendientes de envio ---';
SELECT n.id_notificacion, u.correo, n.tipo, n.asunto, n.estado
FROM dbo.notificacion n JOIN dbo.usuario u ON u.id_usuario = n.id_usuario
WHERE n.estado = 'PENDIENTE'
ORDER BY n.id_notificacion;
GO

/* ---------- Pruebas de integridad: cada bloque DEBE fallar con el error indicado ---------- */
PRINT '--- 12. Integridad: reservar una franja ya ocupada (espera error 50017) ---';
BEGIN TRY
    DECLARE @sol INT, @paciente INT, @medico INT, @franja INT;
    SELECT TOP (1) @franja = c.id_franja FROM dbo.cita c WHERE c.estado <> 'CANCELADA' ORDER BY c.id_cita;
    SELECT TOP (1) @paciente = id_paciente FROM dbo.paciente WHERE cedula = '9900000010';
    SELECT TOP (1) @medico = id_medico FROM dbo.medico;
    EXEC dbo.sp_reservar_cita @id_paciente = @paciente, @id_franja = @franja,
                              @id_medico = @medico, @ids_examen = N'[1]', @id_solicitud = @sol OUTPUT;
    PRINT 'ERROR: debio rechazarse la reserva duplicada';
END TRY
BEGIN CATCH
    PRINT CONCAT('OK, rechazada con error ', ERROR_NUMBER(), ': ', ERROR_MESSAGE());
END CATCH;
GO

PRINT '--- 13. Integridad: dos pagos aprobados para la misma solicitud (espera error 2601) ---';
BEGIN TRY
    DECLARE @s INT = (SELECT TOP (1) id_solicitud FROM dbo.pago WHERE estado = 'APROBADO');
    INSERT INTO dbo.pago (id_solicitud, monto, estado) VALUES (@s, 1.00, 'APROBADO');
    PRINT 'ERROR: debio rechazarse el segundo pago aprobado';
END TRY
BEGIN CATCH
    PRINT CONCAT('OK, rechazado con error ', ERROR_NUMBER(), ': ', ERROR_MESSAGE());
END CATCH;
GO

PRINT '--- 14. Integridad: resultado duplicado para un examen (espera error 50052) ---';
BEGIN TRY
    DECLARE @det INT = (SELECT TOP (1) id_detalle FROM dbo.resultado);
    DECLARE @lab INT = (SELECT TOP (1) id_laboratorista FROM dbo.laboratorista);
    EXEC dbo.sp_registrar_resultado @id_detalle = @det, @id_laboratorista = @lab, @valor_numerico = 1;
    PRINT 'ERROR: debio rechazarse el resultado duplicado';
END TRY
BEGIN CATCH
    PRINT CONCAT('OK, rechazado con error ', ERROR_NUMBER(), ': ', ERROR_MESSAGE());
END CATCH;
GO

PRINT '--- 15. Integridad: un medico ajeno intenta tratar una solicitud (espera error 50060) ---';
BEGIN TRY
    DECLARE @sol2 INT = (SELECT TOP (1) id_solicitud FROM dbo.solicitud WHERE estado = 'REVISADA');
    DECLARE @ajeno INT = (SELECT TOP (1) m.id_medico FROM dbo.medico m
                          WHERE m.id_medico <> (SELECT id_medico FROM dbo.solicitud WHERE id_solicitud = @sol2));
    EXEC dbo.sp_registrar_observacion @id_solicitud = @sol2, @id_medico = @ajeno, @texto = N'Intento no autorizado';
    PRINT 'ERROR: debio rechazarse al medico ajeno';
END TRY
BEGIN CATCH
    PRINT CONCAT('OK, rechazado con error ', ERROR_NUMBER(), ': ', ERROR_MESSAGE());
END CATCH;
GO
