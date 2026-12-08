/* =====================================================================
   Fase VI: experimento de concurrencia CON Y SIN mecanismos de proteccion.
   Usa tablas propias (exp_cita), aisladas del sistema real. Varias sesiones intentan
   reservar la MISMA franja a la vez; la franja solo admite una cita.

   Modos:
     SIN_PROTECCION  comprueba si esta libre y luego inserta, sin transaccion ni restriccion
     TRANSACCION     igual, dentro de una transaccion pero sin bloqueos explicitos
     BLOQUEO         transaccion + UPDLOCK/HOLDLOCK en la comprobacion
     RESTRICCION     solo un indice unico, sin comprobar antes
     COMPLETA        bloqueo + indice unico (lo que usa sp_reservar_cita)

   @espera_ms simula el tiempo de proceso entre comprobar e insertar (en un sistema real
   hay validaciones, red y otras consultas en ese intervalo).
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
DROP TABLE IF EXISTS dbo.exp_cita;
GO
CREATE TABLE dbo.exp_cita (
    id         INT IDENTITY(1,1) NOT NULL CONSTRAINT pk_exp_cita PRIMARY KEY,
    modo       VARCHAR(20)  NOT NULL,
    ronda      INT          NOT NULL,
    id_franja  INT          NOT NULL,
    sesion     INT          NOT NULL,
    fecha      DATETIME2(3) NOT NULL CONSTRAINT df_exp_cita_fecha DEFAULT (SYSUTCDATETIME())
);
CREATE INDEX ix_exp_cita_busqueda ON dbo.exp_cita (modo, ronda, id_franja);
-- La restriccion solo existe para los modos que la usan.
CREATE UNIQUE INDEX ux_exp_cita_unica ON dbo.exp_cita (modo, ronda, id_franja) WHERE modo IN ('RESTRICCION', 'COMPLETA');
GO

CREATE OR ALTER PROCEDURE dbo.sp_exp_reservar
    @modo VARCHAR(20), @ronda INT, @id_franja INT, @sesion INT, @espera_ms INT = 20
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @demora VARCHAR(12) = '00:00:00.' + RIGHT('000' + CAST(@espera_ms AS VARCHAR(3)), 3);

    IF @modo = 'SIN_PROTECCION'
    BEGIN
        IF EXISTS (SELECT 1 FROM dbo.exp_cita WHERE modo = @modo AND ronda = @ronda AND id_franja = @id_franja)
            THROW 50017, 'La franja ya fue reservada.', 1;
        WAITFOR DELAY @demora;
        INSERT INTO dbo.exp_cita (modo, ronda, id_franja, sesion) VALUES (@modo, @ronda, @id_franja, @sesion);
    END
    ELSE IF @modo = 'TRANSACCION'
    BEGIN
        BEGIN TRANSACTION;
        IF EXISTS (SELECT 1 FROM dbo.exp_cita WHERE modo = @modo AND ronda = @ronda AND id_franja = @id_franja)
        BEGIN ROLLBACK TRANSACTION; THROW 50017, 'La franja ya fue reservada.', 1; END
        WAITFOR DELAY @demora;
        INSERT INTO dbo.exp_cita (modo, ronda, id_franja, sesion) VALUES (@modo, @ronda, @id_franja, @sesion);
        COMMIT TRANSACTION;
    END
    ELSE IF @modo IN ('BLOQUEO', 'COMPLETA')
    BEGIN
        BEGIN TRANSACTION;
        IF EXISTS (SELECT 1 FROM dbo.exp_cita WITH (UPDLOCK, HOLDLOCK) WHERE modo = @modo AND ronda = @ronda AND id_franja = @id_franja)
        BEGIN ROLLBACK TRANSACTION; THROW 50017, 'La franja ya fue reservada.', 1; END
        WAITFOR DELAY @demora;
        INSERT INTO dbo.exp_cita (modo, ronda, id_franja, sesion) VALUES (@modo, @ronda, @id_franja, @sesion);
        COMMIT TRANSACTION;
    END
    ELSE IF @modo = 'RESTRICCION'
    BEGIN
        WAITFOR DELAY @demora;
        INSERT INTO dbo.exp_cita (modo, ronda, id_franja, sesion) VALUES (@modo, @ronda, @id_franja, @sesion);
    END
    ELSE
        THROW 50099, 'Modo desconocido.', 1;
END;
GO
