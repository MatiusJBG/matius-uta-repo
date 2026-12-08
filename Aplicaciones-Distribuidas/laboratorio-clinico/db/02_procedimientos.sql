/* =====================================================================
   Laboratorio clinico distribuido - Fase II
   02_procedimientos.sql: operaciones criticas como procedimientos
   almacenados con transacciones.

   Ejecutar DESPUES de 01_esquema.sql, con sqlcmd -I.

   Catalogo de errores de negocio (THROW):
     50010 JSON de examenes invalido       50011 Sin examenes
     50012 Examen inexistente o inactivo   50013 Paciente inexistente
     50014 Medico inexistente              50015 Franja no disponible
     50016 Franja en el pasado             50017 Franja ya reservada
     50020 Cita no cancelable              50021 Cita con pago aprobado
     50030 Solicitud inexistente o cita cancelada
     50031 Solicitud ya pagada
     50040 Estado de pago invalido         50041 Pago inexistente
     50042 Pago ya finalizado
     50050 Detalle inexistente o cita cancelada
     50051 Resultado sin valor            50052 Resultado ya registrado
     50053 Laboratorista inexistente
     50060 Medico no es el tratante        50061 Resultados aun no listos
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------------------------------------------------------------------
   sp_reservar_cita
   Crea cita + solicitud + detalle en UNA transaccion.
   Control de concurrencia en tres capas:
     1) UPDLOCK + HOLDLOCK sobre la fila de la franja serializa a los
        pacientes que compiten por el mismo horario.
     2) Se revisa si la franja ya tiene cita vigente.
     3) El indice unico filtrado ux_cita_franja_vigente es la garantia
        final aunque algo falle en las capas anteriores.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_reservar_cita
    @id_paciente  INT,
    @id_franja    INT,
    @id_medico    INT,
    @ids_examen   NVARCHAR(MAX),      -- arreglo JSON, ejemplo: [1,3,5]
    @id_solicitud INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @id_cita INT, @id_usuario INT, @inicio DATETIME2(0), @activa BIT, @bloqueo INT;
    DECLARE @examenes TABLE (id_tipo_examen INT PRIMARY KEY);   -- INT: un id enorme debe dar "no existe" (50012), no un desbordamiento

    IF @ids_examen IS NULL OR ISJSON(@ids_examen) <> 1
        THROW 50010, 'La lista de examenes no es un arreglo JSON valido.', 1;

    INSERT INTO @examenes (id_tipo_examen)
    SELECT DISTINCT CAST([value] AS INT) FROM OPENJSON(@ids_examen);

    IF NOT EXISTS (SELECT 1 FROM @examenes)
        THROW 50011, 'Debe seleccionar al menos un examen.', 1;

    IF EXISTS (SELECT 1
               FROM @examenes e
               LEFT JOIN dbo.tipo_examen t
                      ON t.id_tipo_examen = e.id_tipo_examen AND t.activo = 1
               WHERE t.id_tipo_examen IS NULL)
        THROW 50012, 'Algun examen no existe o no esta activo.', 1;

    SELECT @id_usuario = id_usuario FROM dbo.paciente WHERE id_paciente = @id_paciente;
    IF @id_usuario IS NULL
        THROW 50013, 'El paciente no existe.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.medico WHERE id_medico = @id_medico)
        THROW 50014, 'El medico no existe.', 1;

    SELECT @inicio = inicio, @activa = activa FROM dbo.franja WHERE id_franja = @id_franja;
    IF @inicio IS NULL OR @activa = 0
        THROW 50015, 'La franja no existe o no esta disponible.', 1;

    -- Las franjas se guardan en hora local de Ecuador (UTC-5, sin horario de verano).
    IF @inicio <= DATEADD(HOUR, -5, SYSUTCDATETIME())
        THROW 50016, 'La franja seleccionada ya paso.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Capa 1: serializa a quienes compiten por esta franja.
        SELECT @bloqueo = id_franja
        FROM dbo.franja WITH (UPDLOCK, HOLDLOCK)
        WHERE id_franja = @id_franja;

        -- Capa 2: validacion explicita dentro de la transaccion.
        IF EXISTS (SELECT 1 FROM dbo.cita WHERE id_franja = @id_franja AND estado <> 'CANCELADA')
            THROW 50017, 'La franja ya fue reservada por otro paciente.', 1;

        -- Capa 3: el indice unico filtrado rechaza duplicados si llegara a fallar lo anterior.
        INSERT INTO dbo.cita (id_paciente, id_franja) VALUES (@id_paciente, @id_franja);
        SET @id_cita = SCOPE_IDENTITY();

        INSERT INTO dbo.solicitud (id_cita, id_medico) VALUES (@id_cita, @id_medico);
        SET @id_solicitud = SCOPE_IDENTITY();

        INSERT INTO dbo.detalle_solicitud (id_solicitud, id_tipo_examen, precio_unitario)
        SELECT @id_solicitud, t.id_tipo_examen, t.precio
        FROM @examenes e
        JOIN dbo.tipo_examen t ON t.id_tipo_examen = e.id_tipo_examen;

        UPDATE dbo.solicitud
           SET total = (SELECT SUM(precio_unitario) FROM dbo.detalle_solicitud
                        WHERE id_solicitud = @id_solicitud)
         WHERE id_solicitud = @id_solicitud;

        INSERT INTO dbo.notificacion (id_usuario, id_solicitud, tipo, asunto)
        VALUES (@id_usuario, @id_solicitud, 'CITA_CONFIRMADA', N'Su cita ha sido confirmada');

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50017, 'La franja ya fue reservada por otro paciente.', 1;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   sp_cancelar_cita: libera la franja. No permite cancelar si ya hay
   un pago aprobado (requeriria reembolso, fuera del alcance).
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_cancelar_cita
    @id_cita INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @estado VARCHAR(12);
        SELECT @estado = estado FROM dbo.cita WITH (UPDLOCK, HOLDLOCK) WHERE id_cita = @id_cita;

        IF @estado IS NULL OR @estado <> 'CONFIRMADA'
            THROW 50020, 'Solo se puede cancelar una cita confirmada.', 1;

        IF EXISTS (SELECT 1
                   FROM dbo.solicitud s
                   JOIN dbo.pago p ON p.id_solicitud = s.id_solicitud AND p.estado = 'APROBADO'
                   WHERE s.id_cita = @id_cita)
            THROW 50021, 'La cita tiene un pago aprobado y requiere reembolso.', 1;

        UPDATE dbo.cita SET estado = 'CANCELADA' WHERE id_cita = @id_cita;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   sp_crear_pago: registra la solicitud de pago (estado PENDIENTE).
   Es idempotente: si ya existe un pago pendiente, lo devuelve.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_crear_pago
    @id_solicitud       INT,
    @referencia_externa VARCHAR(100) = NULL,
    @id_pago            INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- Un parametro OUTPUT conserva el valor con el que lo llama el cliente: se limpia
    -- para no confundir un pago anterior con el pendiente de esta solicitud.
    SET @id_pago = NULL;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @total DECIMAL(10,2), @estado_cita VARCHAR(12);
        SELECT @total = s.total, @estado_cita = c.estado
        FROM dbo.solicitud s WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.cita c ON c.id_cita = s.id_cita
        WHERE s.id_solicitud = @id_solicitud;

        IF @total IS NULL OR @estado_cita = 'CANCELADA'
            THROW 50030, 'La solicitud no existe o su cita fue cancelada.', 1;

        IF EXISTS (SELECT 1 FROM dbo.pago WHERE id_solicitud = @id_solicitud AND estado = 'APROBADO')
            THROW 50031, 'La solicitud ya tiene un pago aprobado.', 1;

        SELECT TOP (1) @id_pago = id_pago
        FROM dbo.pago
        WHERE id_solicitud = @id_solicitud AND estado = 'PENDIENTE'
        ORDER BY id_pago DESC;

        IF @id_pago IS NULL
        BEGIN
            INSERT INTO dbo.pago (id_solicitud, monto, referencia_externa)
            VALUES (@id_solicitud, @total, @referencia_externa);
            SET @id_pago = SCOPE_IDENTITY();
        END
        ELSE IF @referencia_externa IS NOT NULL
        BEGIN
            UPDATE dbo.pago
               SET referencia_externa = @referencia_externa,
                   fecha_actualizacion = SYSUTCDATETIME()
             WHERE id_pago = @id_pago;
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   sp_actualizar_estado_pago: aplica la confirmacion de la pasarela.
   - Idempotente: repetir el mismo estado no hace nada (reintentos de
     webhook).
   - Solo se transita desde PENDIENTE.
   - Genera la notificacion al paciente. Si el pago se aprueba y los
     resultados ya estan listos, notifica "resultados listos".
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_actualizar_estado_pago
    @id_pago        INT,
    @estado         VARCHAR(12),
    @motivo_rechazo NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @estado NOT IN ('APROBADO', 'RECHAZADO')
        THROW 50040, 'El estado de pago debe ser APROBADO o RECHAZADO.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @actual VARCHAR(12), @id_solicitud INT, @id_usuario INT, @estado_sol VARCHAR(20);

        SELECT @actual = p.estado, @id_solicitud = p.id_solicitud
        FROM dbo.pago p WITH (UPDLOCK, HOLDLOCK)
        WHERE p.id_pago = @id_pago;

        IF @actual IS NULL
            THROW 50041, 'El pago no existe.', 1;

        IF @actual = @estado
        BEGIN
            COMMIT TRANSACTION;   -- repeticion del mismo evento: sin cambios
            RETURN;
        END

        IF @actual <> 'PENDIENTE'
            THROW 50042, 'El pago ya fue finalizado y no admite cambios.', 1;

        UPDATE dbo.pago
           SET estado = @estado,
               motivo_rechazo = CASE WHEN @estado = 'RECHAZADO' THEN @motivo_rechazo END,
               fecha_actualizacion = SYSUTCDATETIME()
         WHERE id_pago = @id_pago;

        SELECT @id_usuario = pa.id_usuario, @estado_sol = s.estado
        FROM dbo.solicitud s
        JOIN dbo.cita c      ON c.id_cita = s.id_cita
        JOIN dbo.paciente pa ON pa.id_paciente = c.id_paciente
        WHERE s.id_solicitud = @id_solicitud;

        IF @estado = 'APROBADO'
        BEGIN
            INSERT INTO dbo.notificacion (id_usuario, id_solicitud, tipo, asunto)
            VALUES (@id_usuario, @id_solicitud, 'PAGO_APROBADO', N'Su pago fue aprobado');

            IF @estado_sol IN ('RESULTADOS_LISTOS', 'REVISADA')
               AND NOT EXISTS (SELECT 1 FROM dbo.notificacion
                               WHERE id_solicitud = @id_solicitud AND tipo = 'RESULTADOS_LISTOS')
                INSERT INTO dbo.notificacion (id_usuario, id_solicitud, tipo, asunto)
                VALUES (@id_usuario, @id_solicitud, 'RESULTADOS_LISTOS', N'Sus resultados estan disponibles');
        END
        ELSE
        BEGIN
            INSERT INTO dbo.notificacion (id_usuario, id_solicitud, tipo, asunto)
            VALUES (@id_usuario, @id_solicitud, 'PAGO_RECHAZADO',
                    N'Su pago fue rechazado, puede intentarlo nuevamente');
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   sp_registrar_resultado: un valor por examen solicitado.
   Calcula si esta fuera de rango segun el catalogo y actualiza el
   estado de la solicitud. Notifica "resultados listos" solo cuando
   todos los examenes tienen resultado Y el pago esta aprobado.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_registrar_resultado
    @id_detalle       INT,
    @id_laboratorista INT,
    @valor_numerico   DECIMAL(12,3) = NULL,
    @valor_texto      NVARCHAR(200) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @valor_numerico IS NULL AND (@valor_texto IS NULL OR LEN(LTRIM(RTRIM(@valor_texto))) = 0)
        THROW 50051, 'Debe indicar un valor numerico o un valor de texto.', 1;

    IF NOT EXISTS (SELECT 1 FROM dbo.laboratorista WHERE id_laboratorista = @id_laboratorista)
        THROW 50053, 'El laboratorista no existe.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @id_solicitud INT, @id_cita INT, @estado_cita VARCHAR(12),
                @min DECIMAL(12,3), @max DECIMAL(12,3), @fuera BIT, @id_usuario INT;

        SELECT @id_solicitud = s.id_solicitud, @id_cita = c.id_cita, @estado_cita = c.estado,
               @min = te.valor_referencia_min, @max = te.valor_referencia_max,
               @id_usuario = pa.id_usuario
        FROM dbo.detalle_solicitud d WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.solicitud s    ON s.id_solicitud = d.id_solicitud
        JOIN dbo.cita c         ON c.id_cita = s.id_cita
        JOIN dbo.paciente pa    ON pa.id_paciente = c.id_paciente
        JOIN dbo.tipo_examen te ON te.id_tipo_examen = d.id_tipo_examen
        WHERE d.id_detalle = @id_detalle;

        IF @id_solicitud IS NULL OR @estado_cita = 'CANCELADA'
            THROW 50050, 'El examen solicitado no existe o su cita fue cancelada.', 1;

        IF EXISTS (SELECT 1 FROM dbo.resultado WHERE id_detalle = @id_detalle)
            THROW 50052, 'Este examen ya tiene un resultado registrado.', 1;

        SET @fuera = CASE
            WHEN @valor_numerico IS NULL OR (@min IS NULL AND @max IS NULL) THEN NULL
            WHEN (@min IS NOT NULL AND @valor_numerico < @min)
              OR (@max IS NOT NULL AND @valor_numerico > @max) THEN 1
            ELSE 0 END;

        INSERT INTO dbo.resultado (id_detalle, id_laboratorista, valor_numerico, valor_texto, fuera_de_rango)
        VALUES (@id_detalle, @id_laboratorista, @valor_numerico, @valor_texto, @fuera);

        UPDATE dbo.cita SET estado = 'ATENDIDA' WHERE id_cita = @id_cita AND estado = 'CONFIRMADA';

        IF (SELECT COUNT(*) FROM dbo.detalle_solicitud WHERE id_solicitud = @id_solicitud)
         = (SELECT COUNT(*) FROM dbo.resultado r
            JOIN dbo.detalle_solicitud d ON d.id_detalle = r.id_detalle
            WHERE d.id_solicitud = @id_solicitud)
        BEGIN
            UPDATE dbo.solicitud SET estado = 'RESULTADOS_LISTOS'
             WHERE id_solicitud = @id_solicitud AND estado IN ('PENDIENTE', 'EN_PROCESO');

            IF EXISTS (SELECT 1 FROM dbo.pago WHERE id_solicitud = @id_solicitud AND estado = 'APROBADO')
               AND NOT EXISTS (SELECT 1 FROM dbo.notificacion
                               WHERE id_solicitud = @id_solicitud AND tipo = 'RESULTADOS_LISTOS')
                INSERT INTO dbo.notificacion (id_usuario, id_solicitud, tipo, asunto)
                VALUES (@id_usuario, @id_solicitud, 'RESULTADOS_LISTOS', N'Sus resultados estan disponibles');
        END
        ELSE
        BEGIN
            UPDATE dbo.solicitud SET estado = 'EN_PROCESO'
             WHERE id_solicitud = @id_solicitud AND estado = 'PENDIENTE';
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        IF ERROR_NUMBER() IN (2601, 2627)
            THROW 50052, 'Este examen ya tiene un resultado registrado.', 1;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------------
   sp_registrar_observacion y sp_crear_tratamiento: acciones del
   medico tratante. Solo el medico elegido en la solicitud puede
   actuar, y solo cuando los resultados estan listos.
   --------------------------------------------------------------------- */
CREATE OR ALTER PROCEDURE dbo.sp_registrar_observacion
    @id_solicitud INT,
    @id_medico    INT,
    @texto        NVARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @medico_tratante INT, @estado VARCHAR(20);
        SELECT @medico_tratante = id_medico, @estado = estado
        FROM dbo.solicitud WITH (UPDLOCK, HOLDLOCK)
        WHERE id_solicitud = @id_solicitud;

        IF @medico_tratante IS NULL OR @medico_tratante <> @id_medico
            THROW 50060, 'El medico no es el tratante de esta solicitud.', 1;

        IF @estado NOT IN ('RESULTADOS_LISTOS', 'REVISADA')
            THROW 50061, 'Los resultados de la solicitud aun no estan listos.', 1;

        INSERT INTO dbo.observacion (id_solicitud, id_medico, texto)
        VALUES (@id_solicitud, @id_medico, @texto);

        UPDATE dbo.solicitud SET estado = 'REVISADA' WHERE id_solicitud = @id_solicitud;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_crear_tratamiento
    @id_solicitud   INT,
    @id_medico      INT,
    @diagnostico    NVARCHAR(500),
    @indicaciones   NVARCHAR(2000),
    @fecha_inicio   DATE,
    @fecha_fin      DATE = NULL,
    @id_tratamiento INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @medico_tratante INT, @estado VARCHAR(20);
        SELECT @medico_tratante = id_medico, @estado = estado
        FROM dbo.solicitud WITH (UPDLOCK, HOLDLOCK)
        WHERE id_solicitud = @id_solicitud;

        IF @medico_tratante IS NULL OR @medico_tratante <> @id_medico
            THROW 50060, 'El medico no es el tratante de esta solicitud.', 1;

        IF @estado NOT IN ('RESULTADOS_LISTOS', 'REVISADA')
            THROW 50061, 'Los resultados de la solicitud aun no estan listos.', 1;

        INSERT INTO dbo.tratamiento (id_solicitud, id_medico, diagnostico, indicaciones, fecha_inicio, fecha_fin)
        VALUES (@id_solicitud, @id_medico, @diagnostico, @indicaciones, @fecha_inicio, @fecha_fin);
        SET @id_tratamiento = SCOPE_IDENTITY();

        UPDATE dbo.solicitud SET estado = 'REVISADA' WHERE id_solicitud = @id_solicitud;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO
