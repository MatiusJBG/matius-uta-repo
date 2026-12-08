/* =====================================================================
   Laboratorio clinico distribuido - Fase II
   03_datos_prueba.sql: datos ficticios o sinteticos.

   Ejecutar DESPUES de 01_esquema.sql y 02_procedimientos.sql, con
   sqlcmd -I, sobre tablas vacias (01 las recrea).

   Todos los datos son inventados: correos con dominio .test y cedulas
   con prefijo 99 (no existe esa provincia).

   Credenciales de PRUEBA (solo para esta aplicacion academica):
     - Todos los usuarios comparten la contrasena: Lab2026!Prueba
     - Administrador: admin@labclinico.test
     - Sistema externo (SOAP): externo@labclinico.test
     - Laboratoristas: lab1@labclinico.test, lab2@labclinico.test
     - Medicos: medico1@labclinico.test ... medico3@labclinico.test
     - Pacientes: paciente1@labclinico.test ... paciente10@labclinico.test
   password_hash es un hash scrypt (formato de Werkzeug/Flask).
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET NOCOUNT ON;
GO

/* ---------- Roles ---------- */
INSERT INTO dbo.rol (nombre, descripcion) VALUES
 ('PACIENTE',      N'Reserva citas, paga y consulta sus resultados'),
 ('LABORATORISTA', N'Registra los resultados de los examenes'),
 ('MEDICO',        N'Revisa resultados, deja observaciones y define tratamientos'),
 ('ADMINISTRADOR', N'Administra usuarios, catalogo, franjas y reportes'),
 ('SISTEMA_EXTERNO', N'Sistema externo que consulta resultados y disponibilidad por SOAP');

/* ---------- Permisos ---------- */
INSERT INTO dbo.permiso (codigo, descripcion) VALUES
 ('cita:reservar',          N'Reservar una cita con examenes y medico'),
 ('cita:ver_propias',       N'Ver las propias citas'),
 ('cita:cancelar',          N'Cancelar una cita propia'),
 ('cita:ver_todas',         N'Ver todas las citas'),
 ('franja:gestionar',       N'Crear y desactivar franjas'),
 ('solicitud:ver_propias',  N'Ver las propias solicitudes'),
 ('solicitud:ver_asignadas',N'Ver solicitudes donde es medico tratante'),
 ('solicitud:ver_todas',    N'Ver todas las solicitudes pendientes de analisis'),
 ('pago:crear',             N'Iniciar el pago de una solicitud propia'),
 ('pago:ver_propios',       N'Ver los propios pagos'),
 ('pago:ver_todos',         N'Ver todos los pagos'),
 ('resultado:registrar',    N'Registrar resultados de examenes'),
 ('resultado:ver_propios',  N'Ver resultados propios liberados'),
 ('resultado:ver_asignados',N'Ver resultados de sus pacientes'),
 ('observacion:registrar',  N'Registrar observaciones de seguimiento'),
 ('tratamiento:registrar',  N'Definir tratamientos'),
 ('tratamiento:ver_propios',N'Ver los propios tratamientos'),
 ('tipo_examen:gestionar',  N'Administrar el catalogo de examenes'),
 ('usuario:gestionar',      N'Crear usuarios y asignar roles'),
 ('reporte:resultados',     N'Descargar el informe PDF de resultados'),
 ('reporte:administrativo', N'Ver y descargar el resumen administrativo'),
 ('notificacion:ver_propias', N'Ver las propias notificaciones por correo'),
 ('soap:consultar', N'Consumir el servicio SOAP');

-- PACIENTE
INSERT INTO dbo.rol_permiso (id_rol, id_permiso)
SELECT r.id_rol, p.id_permiso FROM dbo.rol r JOIN dbo.permiso p
  ON p.codigo IN ('cita:reservar','cita:ver_propias','cita:cancelar','solicitud:ver_propias',
                  'pago:crear','pago:ver_propios','resultado:ver_propios','tratamiento:ver_propios',
                  'reporte:resultados','notificacion:ver_propias')
WHERE r.nombre = 'PACIENTE';

-- LABORATORISTA
INSERT INTO dbo.rol_permiso (id_rol, id_permiso)
SELECT r.id_rol, p.id_permiso FROM dbo.rol r JOIN dbo.permiso p
  ON p.codigo IN ('solicitud:ver_todas','resultado:registrar','cita:ver_todas')
WHERE r.nombre = 'LABORATORISTA';

-- MEDICO
INSERT INTO dbo.rol_permiso (id_rol, id_permiso)
SELECT r.id_rol, p.id_permiso FROM dbo.rol r JOIN dbo.permiso p
  ON p.codigo IN ('solicitud:ver_asignadas','resultado:ver_asignados','observacion:registrar',
                  'tratamiento:registrar','reporte:resultados')
WHERE r.nombre = 'MEDICO';

-- ADMINISTRADOR
INSERT INTO dbo.rol_permiso (id_rol, id_permiso)
SELECT r.id_rol, p.id_permiso FROM dbo.rol r JOIN dbo.permiso p
  ON p.codigo IN ('franja:gestionar','cita:ver_todas','solicitud:ver_todas','pago:ver_todos',
                  'tipo_examen:gestionar','usuario:gestionar','reporte:administrativo')
WHERE r.nombre = 'ADMINISTRADOR';

-- SISTEMA_EXTERNO
INSERT INTO dbo.rol_permiso (id_rol, id_permiso)
SELECT r.id_rol, p.id_permiso FROM dbo.rol r JOIN dbo.permiso p ON p.codigo = 'soap:consultar'
WHERE r.nombre = 'SISTEMA_EXTERNO';

/* ---------- Usuarios ---------- */
DECLARE @hash VARCHAR(255) = 'scrypt:32768:8:1$SbPdGGmtGe8VfvX7$57f17dd59794ec923f79fa3d448fd4a3679555874944d781a118d1c49626d8989dee0b0d3f1b6f9665b318e10ede60e41259124dee7534dc034611ed14478fc1';

INSERT INTO dbo.usuario (id_rol, correo, password_hash)
SELECT r.id_rol, v.correo, @hash
FROM (VALUES
  ('ADMINISTRADOR','admin@labclinico.test'),
  ('SISTEMA_EXTERNO','externo@labclinico.test'),
  ('LABORATORISTA','lab1@labclinico.test'),
  ('LABORATORISTA','lab2@labclinico.test'),
  ('MEDICO','medico1@labclinico.test'),
  ('MEDICO','medico2@labclinico.test'),
  ('MEDICO','medico3@labclinico.test'),
  ('PACIENTE','paciente1@labclinico.test'),
  ('PACIENTE','paciente2@labclinico.test'),
  ('PACIENTE','paciente3@labclinico.test'),
  ('PACIENTE','paciente4@labclinico.test'),
  ('PACIENTE','paciente5@labclinico.test'),
  ('PACIENTE','paciente6@labclinico.test'),
  ('PACIENTE','paciente7@labclinico.test'),
  ('PACIENTE','paciente8@labclinico.test'),
  ('PACIENTE','paciente9@labclinico.test'),
  ('PACIENTE','paciente10@labclinico.test')
) AS v (rol, correo)
JOIN dbo.rol r ON r.nombre = v.rol;

INSERT INTO dbo.laboratorista (id_usuario, nombres, apellidos)
SELECT u.id_usuario, v.nombres, v.apellidos
FROM (VALUES
  ('lab1@labclinico.test', N'Sofia',  N'Andrade Lopez'),
  ('lab2@labclinico.test', N'Marcos', N'Villacis Mena')
) AS v (correo, nombres, apellidos)
JOIN dbo.usuario u ON u.correo = v.correo;

INSERT INTO dbo.medico (id_usuario, nombres, apellidos, especialidad, registro_profesional)
SELECT u.id_usuario, v.nombres, v.apellidos, v.especialidad, v.registro
FROM (VALUES
  ('medico1@labclinico.test', N'Camila',  N'Rivera Soto',   N'Medicina interna', 'REG-0001'),
  ('medico2@labclinico.test', N'Andres',  N'Paredes Cruz',  N'Endocrinologia',   'REG-0002'),
  ('medico3@labclinico.test', N'Valeria', N'Montalvo Ruiz', N'Hematologia',      'REG-0003')
) AS v (correo, nombres, apellidos, especialidad, registro)
JOIN dbo.usuario u ON u.correo = v.correo;

INSERT INTO dbo.paciente (id_usuario, cedula, nombres, apellidos, fecha_nacimiento, telefono)
SELECT u.id_usuario, v.cedula, v.nombres, v.apellidos, v.nacimiento, v.telefono
FROM (VALUES
  ('paciente1@labclinico.test',  '9900000001', N'Lucia',    N'Herrera Naranjo',  CAST('1990-03-14' AS DATE), '0990000001'),
  ('paciente2@labclinico.test',  '9900000002', N'Diego',    N'Salazar Pinto',    CAST('1985-07-02' AS DATE), '0990000002'),
  ('paciente3@labclinico.test',  '9900000003', N'Marta',    N'Cevallos Ortiz',   CAST('1978-11-23' AS DATE), '0990000003'),
  ('paciente4@labclinico.test',  '9900000004', N'Joel',     N'Barrera Lara',     CAST('2001-01-30' AS DATE), '0990000004'),
  ('paciente5@labclinico.test',  '9900000005', N'Paula',    N'Mejia Cardenas',   CAST('1969-09-09' AS DATE), '0990000005'),
  ('paciente6@labclinico.test',  '9900000006', N'Esteban',  N'Guerrero Vera',    CAST('1994-05-18' AS DATE), '0990000006'),
  ('paciente7@labclinico.test',  '9900000007', N'Renata',   N'Tapia Moreno',     CAST('1988-12-05' AS DATE), '0990000007'),
  ('paciente8@labclinico.test',  '9900000008', N'Bruno',    N'Altamirano Silva', CAST('1975-04-27' AS DATE), '0990000008'),
  ('paciente9@labclinico.test',  '9900000009', N'Carla',    N'Zambrano Ochoa',   CAST('1999-08-16' AS DATE), '0990000009'),
  ('paciente10@labclinico.test', '9900000010', N'Hector',   N'Espinosa Rojas',   CAST('1962-02-11' AS DATE), '0990000010')
) AS v (correo, cedula, nombres, apellidos, nacimiento, telefono)
JOIN dbo.usuario u ON u.correo = v.correo;

/* ---------- Catalogo de examenes ---------- */
INSERT INTO dbo.tipo_examen (codigo, nombre, descripcion, unidad, valor_referencia_min, valor_referencia_max, precio) VALUES
 ('GLU', N'Glucosa en ayunas',  N'Nivel de glucosa en sangre en ayunas',        'mg/dL',   70,     100,    3.50),
 ('COL', N'Colesterol total',   N'Colesterol total en sangre',                  'mg/dL',   0,      200,    4.50),
 ('TRI', N'Trigliceridos',      N'Trigliceridos en sangre',                     'mg/dL',   0,      150,    4.50),
 ('HDL', N'Colesterol HDL',     N'Colesterol de alta densidad',                 'mg/dL',   40,     100,    5.00),
 ('LDL', N'Colesterol LDL',     N'Colesterol de baja densidad',                 'mg/dL',   0,      130,    5.00),
 ('HGB', N'Hemoglobina',        N'Concentracion de hemoglobina',                'g/dL',    12,     17.5,   3.00),
 ('HCT', N'Hematocrito',        N'Porcentaje de globulos rojos en sangre',      '%',       36,     52,     3.00),
 ('LEU', N'Leucocitos',         N'Recuento de globulos blancos',                '/uL',     4000,   11000,  3.00),
 ('PLT', N'Plaquetas',          N'Recuento de plaquetas',                       '/uL',     150000, 450000, 3.00),
 ('CRE', N'Creatinina',         N'Creatinina serica',                           'mg/dL',   0.6,    1.3,    4.00),
 ('URE', N'Urea',               N'Urea en sangre',                              'mg/dL',   15,     45,     4.00),
 ('TSH', N'TSH',                N'Hormona estimulante de la tiroides',          'uIU/mL',  0.4,    4.0,    9.00),
 ('ACU', N'Acido urico',        N'Acido urico serico',                          'mg/dL',   3.5,    7.2,    4.00),
 ('ORI', N'Examen de orina',    N'Examen fisico-quimico de orina (texto)',      NULL,      NULL,   NULL,   4.00);

/* ---------- Franjas: dias habiles de los proximos 14 dias, 08:00 a 12:00, cada 30 min ----------
   Hora local de Ecuador (UTC-5). */
DECLARE @hoy DATE = CAST(DATEADD(HOUR, -5, SYSUTCDATETIME()) AS DATE);
DECLARE @dia INT = 1, @hora INT;
WHILE @dia <= 14
BEGIN
    DECLARE @fecha DATE = DATEADD(DAY, @dia, @hoy);
    -- 1900-01-06 fue sabado: el residuo 0 es sabado y 1 es domingo (sin depender del idioma)
    IF (DATEDIFF(DAY, '19000106', @fecha) % 7) NOT IN (0, 1)
    BEGIN
        SET @hora = 0;
        WHILE @hora < 8
        BEGIN
            INSERT INTO dbo.franja (inicio, fin)
            VALUES (DATEADD(MINUTE, 480 + @hora * 30, CAST(@fecha AS DATETIME2(0))),
                    DATEADD(MINUTE, 480 + @hora * 30 + 30, CAST(@fecha AS DATETIME2(0))));
            SET @hora += 1;
        END
    END
    SET @dia += 1;
END;
GO

/* ---------- Operaciones de ejemplo (usan los procedimientos almacenados) ----------
   Dos procedimientos TEMPORALES (#) abrevian el script; desaparecen al cerrar la sesion. */
CREATE PROCEDURE #seed_reservar
    @cedula CHAR(10), @n_franja INT, @id_medico INT, @codigos NVARCHAR(200), @id_solicitud INT OUTPUT
AS
BEGIN
    DECLARE @p INT = (SELECT id_paciente FROM dbo.paciente WHERE cedula = @cedula);
    DECLARE @fr INT = (SELECT id_franja FROM (SELECT id_franja, ROW_NUMBER() OVER (ORDER BY inicio) AS rn FROM dbo.franja) x WHERE rn = @n_franja);
    DECLARE @json NVARCHAR(MAX) = (SELECT '[' + STRING_AGG(CAST(id_tipo_examen AS VARCHAR(5)), ',') + ']'
                                   FROM dbo.tipo_examen
                                   WHERE codigo IN (SELECT LTRIM(RTRIM([value])) FROM STRING_SPLIT(@codigos, ',')));
    EXEC dbo.sp_reservar_cita @id_paciente = @p, @id_franja = @fr, @id_medico = @id_medico,
                              @ids_examen = @json, @id_solicitud = @id_solicitud OUTPUT;
END;
GO
CREATE PROCEDURE #seed_resultado
    @id_solicitud INT, @codigo VARCHAR(20), @id_lab INT, @num DECIMAL(12,3) = NULL, @txt NVARCHAR(200) = NULL
AS
BEGIN
    DECLARE @det INT = (SELECT d.id_detalle
                        FROM dbo.detalle_solicitud d
                        JOIN dbo.tipo_examen t ON t.id_tipo_examen = d.id_tipo_examen
                        WHERE d.id_solicitud = @id_solicitud AND t.codigo = @codigo);
    EXEC dbo.sp_registrar_resultado @id_detalle = @det, @id_laboratorista = @id_lab,
                                    @valor_numerico = @num, @valor_texto = @txt;
END;
GO

DECLARE @sol INT, @pago INT, @trat INT, @cita INT;
DECLARE @lab1 INT = (SELECT l.id_laboratorista FROM dbo.laboratorista l JOIN dbo.usuario u ON u.id_usuario = l.id_usuario WHERE u.correo = 'lab1@labclinico.test');
DECLARE @lab2 INT = (SELECT l.id_laboratorista FROM dbo.laboratorista l JOIN dbo.usuario u ON u.id_usuario = l.id_usuario WHERE u.correo = 'lab2@labclinico.test');
DECLARE @m1 INT = (SELECT m.id_medico FROM dbo.medico m JOIN dbo.usuario u ON u.id_usuario = m.id_usuario WHERE u.correo = 'medico1@labclinico.test');
DECLARE @m2 INT = (SELECT m.id_medico FROM dbo.medico m JOIN dbo.usuario u ON u.id_usuario = m.id_usuario WHERE u.correo = 'medico2@labclinico.test');
DECLARE @m3 INT = (SELECT m.id_medico FROM dbo.medico m JOIN dbo.usuario u ON u.id_usuario = m.id_usuario WHERE u.correo = 'medico3@labclinico.test');

/* Caso 1: flujo completo. Paciente 1, medico 2. Pago aprobado, glucosa fuera de rango,
   el medico deja una observacion y un tratamiento. */
EXEC #seed_reservar @cedula = '9900000001', @n_franja = 1, @id_medico = @m2, @codigos = 'GLU,COL,TRI', @id_solicitud = @sol OUTPUT;
EXEC dbo.sp_crear_pago @id_solicitud = @sol, @referencia_externa = 'pi_test_seed_0001', @id_pago = @pago OUTPUT;
EXEC dbo.sp_actualizar_estado_pago @id_pago = @pago, @estado = 'APROBADO';
EXEC #seed_resultado @id_solicitud = @sol, @codigo = 'GLU', @id_lab = @lab1, @num = 118;
EXEC #seed_resultado @id_solicitud = @sol, @codigo = 'COL', @id_lab = @lab1, @num = 185;
EXEC #seed_resultado @id_solicitud = @sol, @codigo = 'TRI', @id_lab = @lab1, @num = 142;
EXEC dbo.sp_registrar_observacion @id_solicitud = @sol, @id_medico = @m2,
     @texto = N'Glucosa en ayunas elevada. Se recomienda repetir el examen en 30 dias.';
EXEC dbo.sp_crear_tratamiento @id_solicitud = @sol, @id_medico = @m2, @diagnostico = N'Glucosa en ayunas alterada',
     @indicaciones = N'Dieta baja en azucares simples y 30 minutos de actividad fisica diaria. Control en 30 dias.',
     @fecha_inicio = '2026-11-20', @fecha_fin = '2026-12-20', @id_tratamiento = @trat OUTPUT;

/* Caso 2: resultados listos sin revision medica. Paciente 2, medico 3, hemograma con hemoglobina baja. */
EXEC #seed_reservar @cedula = '9900000002', @n_franja = 2, @id_medico = @m3, @codigos = 'HGB,HCT,LEU,PLT', @id_solicitud = @sol OUTPUT;
EXEC dbo.sp_crear_pago @id_solicitud = @sol, @referencia_externa = 'pi_test_seed_0002', @id_pago = @pago OUTPUT;
EXEC dbo.sp_actualizar_estado_pago @id_pago = @pago, @estado = 'APROBADO';
EXEC #seed_resultado @id_solicitud = @sol, @codigo = 'HGB', @id_lab = @lab2, @num = 10.8;
EXEC #seed_resultado @id_solicitud = @sol, @codigo = 'HCT', @id_lab = @lab2, @num = 33;
EXEC #seed_resultado @id_solicitud = @sol, @codigo = 'LEU', @id_lab = @lab2, @num = 7200;
EXEC #seed_resultado @id_solicitud = @sol, @codigo = 'PLT', @id_lab = @lab2, @num = 255000;

/* Caso 3: pago rechazado y aprobado en un segundo intento. Paciente 3, medico 2, TSH. */
EXEC #seed_reservar @cedula = '9900000003', @n_franja = 3, @id_medico = @m2, @codigos = 'TSH', @id_solicitud = @sol OUTPUT;
EXEC dbo.sp_crear_pago @id_solicitud = @sol, @referencia_externa = 'pi_test_seed_0003a', @id_pago = @pago OUTPUT;
EXEC dbo.sp_actualizar_estado_pago @id_pago = @pago, @estado = 'RECHAZADO', @motivo_rechazo = N'Tarjeta rechazada (tarjeta de prueba)';
EXEC dbo.sp_crear_pago @id_solicitud = @sol, @referencia_externa = 'pi_test_seed_0003b', @id_pago = @pago OUTPUT;
EXEC dbo.sp_actualizar_estado_pago @id_pago = @pago, @estado = 'APROBADO';

/* Caso 4: cita confirmada con pago pendiente. Paciente 4, medico 1, creatinina y urea. */
EXEC #seed_reservar @cedula = '9900000004', @n_franja = 4, @id_medico = @m1, @codigos = 'CRE,URE', @id_solicitud = @sol OUTPUT;
EXEC dbo.sp_crear_pago @id_solicitud = @sol, @referencia_externa = 'pi_test_seed_0004', @id_pago = @pago OUTPUT;

/* Caso 5: analisis en proceso (un resultado de dos). Paciente 5, medico 1, pago aprobado. */
EXEC #seed_reservar @cedula = '9900000005', @n_franja = 5, @id_medico = @m1, @codigos = 'HDL,LDL', @id_solicitud = @sol OUTPUT;
EXEC dbo.sp_crear_pago @id_solicitud = @sol, @referencia_externa = 'pi_test_seed_0005', @id_pago = @pago OUTPUT;
EXEC dbo.sp_actualizar_estado_pago @id_pago = @pago, @estado = 'APROBADO';
EXEC #seed_resultado @id_solicitud = @sol, @codigo = 'HDL', @id_lab = @lab1, @num = 52;

/* Caso 6: cita cancelada, la franja queda libre. Paciente 6, medico 3, acido urico. */
EXEC #seed_reservar @cedula = '9900000006', @n_franja = 6, @id_medico = @m3, @codigos = 'ACU', @id_solicitud = @sol OUTPUT;
SET @cita = (SELECT id_cita FROM dbo.solicitud WHERE id_solicitud = @sol);
EXEC dbo.sp_cancelar_cita @id_cita = @cita;

/* Caso 7: resultados listos ANTES del pago; el aviso "resultados listos" sale al aprobar el pago.
   Paciente 7, medico 1, examen de orina con valor de texto. */
EXEC #seed_reservar @cedula = '9900000007', @n_franja = 7, @id_medico = @m1, @codigos = 'ORI', @id_solicitud = @sol OUTPUT;
EXEC #seed_resultado @id_solicitud = @sol, @codigo = 'ORI', @id_lab = @lab2, @txt = N'Aspecto claro, sin hallazgos patologicos.';
EXEC dbo.sp_crear_pago @id_solicitud = @sol, @referencia_externa = 'pi_test_seed_0007', @id_pago = @pago OUTPUT;
EXEC dbo.sp_actualizar_estado_pago @id_pago = @pago, @estado = 'APROBADO';

/* Caso 8: resultado registrado pero NO liberado, porque el pago sigue pendiente.
   Paciente 8, medico 3, acido urico. Demuestra la regla "resultados solo con pago aprobado". */
EXEC #seed_reservar @cedula = '9900000008', @n_franja = 8, @id_medico = @m3, @codigos = 'ACU', @id_solicitud = @sol OUTPUT;
EXEC #seed_resultado @id_solicitud = @sol, @codigo = 'ACU', @id_lab = @lab1, @num = 8.1;
EXEC dbo.sp_crear_pago @id_solicitud = @sol, @referencia_externa = 'pi_test_seed_0008', @id_pago = @pago OUTPUT;
GO

DROP PROCEDURE #seed_resultado;
DROP PROCEDURE #seed_reservar;
GO
