/* =====================================================================
   Laboratorio clinico distribuido - Fase II
   01_esquema.sql: tablas, claves, restricciones e indices
   Motor: Azure SQL Database / SQL Server 2019+ (T-SQL)

   Notas de ejecucion:
   - sqlcmd debe usarse con la opcion -I (QUOTED_IDENTIFIER ON), porque
     los indices filtrados lo requieren.
   - El script es re-ejecutable: elimina las tablas existentes
     (en orden inverso de dependencia) y las vuelve a crear.
   - Convencion: nombres en espanol, snake_case, singular.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

/* ---------- Limpieza (orden inverso de dependencia) ---------- */
DROP TABLE IF EXISTS dbo.cola_replicacion;
DROP TABLE IF EXISTS dbo.auditoria;
DROP TABLE IF EXISTS dbo.notificacion;
DROP TABLE IF EXISTS dbo.pago;
DROP TABLE IF EXISTS dbo.tratamiento;
DROP TABLE IF EXISTS dbo.observacion;
DROP TABLE IF EXISTS dbo.resultado;
DROP TABLE IF EXISTS dbo.detalle_solicitud;
DROP TABLE IF EXISTS dbo.solicitud;
DROP TABLE IF EXISTS dbo.cita;
DROP TABLE IF EXISTS dbo.franja;
DROP TABLE IF EXISTS dbo.tipo_examen;
DROP TABLE IF EXISTS dbo.laboratorista;
DROP TABLE IF EXISTS dbo.medico;
DROP TABLE IF EXISTS dbo.paciente;
DROP TABLE IF EXISTS dbo.usuario;
DROP TABLE IF EXISTS dbo.rol_permiso;
DROP TABLE IF EXISTS dbo.permiso;
DROP TABLE IF EXISTS dbo.rol;
GO

/* ---------- Seguridad: roles y permisos ---------- */
CREATE TABLE dbo.rol (
    id_rol       SMALLINT      IDENTITY(1,1) NOT NULL,
    nombre       VARCHAR(30)   NOT NULL,
    descripcion  NVARCHAR(200) NULL,
    CONSTRAINT pk_rol        PRIMARY KEY (id_rol),
    CONSTRAINT uq_rol_nombre UNIQUE (nombre)
);

CREATE TABLE dbo.permiso (
    id_permiso   SMALLINT      IDENTITY(1,1) NOT NULL,
    codigo       VARCHAR(60)   NOT NULL,   -- ejemplo: resultado:registrar
    descripcion  NVARCHAR(200) NULL,
    CONSTRAINT pk_permiso        PRIMARY KEY (id_permiso),
    CONSTRAINT uq_permiso_codigo UNIQUE (codigo)
);

CREATE TABLE dbo.rol_permiso (
    id_rol      SMALLINT NOT NULL,
    id_permiso  SMALLINT NOT NULL,
    CONSTRAINT pk_rol_permiso PRIMARY KEY (id_rol, id_permiso),
    CONSTRAINT fk_rolperm_rol     FOREIGN KEY (id_rol)     REFERENCES dbo.rol (id_rol),
    CONSTRAINT fk_rolperm_permiso FOREIGN KEY (id_permiso) REFERENCES dbo.permiso (id_permiso)
);

/* ---------- Usuarios y perfiles ---------- */
CREATE TABLE dbo.usuario (
    id_usuario      INT           IDENTITY(1,1) NOT NULL,
    id_rol          SMALLINT      NOT NULL,
    correo          VARCHAR(150)  NOT NULL,
    password_hash   VARCHAR(255)  NOT NULL,
    activo          BIT           NOT NULL CONSTRAINT df_usuario_activo DEFAULT (1),
    fecha_creacion  DATETIME2(0)  NOT NULL CONSTRAINT df_usuario_fecha DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT pk_usuario        PRIMARY KEY (id_usuario),
    CONSTRAINT uq_usuario_correo UNIQUE (correo),
    CONSTRAINT fk_usuario_rol    FOREIGN KEY (id_rol) REFERENCES dbo.rol (id_rol),
    CONSTRAINT ck_usuario_correo CHECK (correo LIKE '_%@_%._%')
);

CREATE TABLE dbo.paciente (
    id_paciente       INT           IDENTITY(1,1) NOT NULL,
    id_usuario        INT           NOT NULL,
    cedula            CHAR(10)      NOT NULL,
    nombres           NVARCHAR(80)  NOT NULL,
    apellidos         NVARCHAR(80)  NOT NULL,
    fecha_nacimiento  DATE          NOT NULL,
    telefono          VARCHAR(20)   NULL,
    CONSTRAINT pk_paciente         PRIMARY KEY (id_paciente),
    CONSTRAINT uq_paciente_usuario UNIQUE (id_usuario),
    CONSTRAINT uq_paciente_cedula  UNIQUE (cedula),
    CONSTRAINT fk_paciente_usuario FOREIGN KEY (id_usuario) REFERENCES dbo.usuario (id_usuario),
    CONSTRAINT ck_paciente_cedula  CHECK (cedula NOT LIKE '%[^0-9]%')
);

CREATE TABLE dbo.medico (
    id_medico             INT           IDENTITY(1,1) NOT NULL,
    id_usuario            INT           NOT NULL,
    nombres               NVARCHAR(80)  NOT NULL,
    apellidos             NVARCHAR(80)  NOT NULL,
    especialidad          NVARCHAR(80)  NOT NULL,
    registro_profesional  VARCHAR(30)   NOT NULL,
    CONSTRAINT pk_medico          PRIMARY KEY (id_medico),
    CONSTRAINT uq_medico_usuario  UNIQUE (id_usuario),
    CONSTRAINT uq_medico_registro UNIQUE (registro_profesional),
    CONSTRAINT fk_medico_usuario  FOREIGN KEY (id_usuario) REFERENCES dbo.usuario (id_usuario)
);

CREATE TABLE dbo.laboratorista (
    id_laboratorista  INT           IDENTITY(1,1) NOT NULL,
    id_usuario        INT           NOT NULL,
    nombres           NVARCHAR(80)  NOT NULL,
    apellidos         NVARCHAR(80)  NOT NULL,
    CONSTRAINT pk_laboratorista         PRIMARY KEY (id_laboratorista),
    CONSTRAINT uq_laboratorista_usuario UNIQUE (id_usuario),
    CONSTRAINT fk_laboratorista_usuario FOREIGN KEY (id_usuario) REFERENCES dbo.usuario (id_usuario)
);

/* ---------- Catalogo de examenes ---------- */
CREATE TABLE dbo.tipo_examen (
    id_tipo_examen       SMALLINT       IDENTITY(1,1) NOT NULL,
    codigo               VARCHAR(20)    NOT NULL,
    nombre               NVARCHAR(100)  NOT NULL,
    descripcion          NVARCHAR(300)  NULL,
    unidad               VARCHAR(20)    NULL,
    valor_referencia_min DECIMAL(12,3)  NULL,
    valor_referencia_max DECIMAL(12,3)  NULL,
    precio               DECIMAL(10,2)  NOT NULL,
    activo               BIT            NOT NULL CONSTRAINT df_tipoexamen_activo DEFAULT (1),
    CONSTRAINT pk_tipo_examen        PRIMARY KEY (id_tipo_examen),
    CONSTRAINT uq_tipo_examen_codigo UNIQUE (codigo),
    CONSTRAINT uq_tipo_examen_nombre UNIQUE (nombre),
    CONSTRAINT ck_tipoexamen_precio  CHECK (precio >= 0),
    CONSTRAINT ck_tipoexamen_rango   CHECK (valor_referencia_min IS NULL
                                         OR valor_referencia_max IS NULL
                                         OR valor_referencia_min <= valor_referencia_max)
);

/* ---------- Agenda: franjas y citas ---------- */
CREATE TABLE dbo.franja (
    id_franja  INT           IDENTITY(1,1) NOT NULL,
    inicio     DATETIME2(0)  NOT NULL,   -- hora local de Ecuador (UTC-5)
    fin        DATETIME2(0)  NOT NULL,
    activa     BIT           NOT NULL CONSTRAINT df_franja_activa DEFAULT (1),
    CONSTRAINT pk_franja        PRIMARY KEY (id_franja),
    CONSTRAINT uq_franja_inicio UNIQUE (inicio),
    CONSTRAINT ck_franja_rango  CHECK (fin > inicio)
);

CREATE TABLE dbo.cita (
    id_cita         INT          IDENTITY(1,1) NOT NULL,
    id_paciente     INT          NOT NULL,
    id_franja       INT          NOT NULL,
    estado          VARCHAR(12)  NOT NULL CONSTRAINT df_cita_estado DEFAULT ('CONFIRMADA'),
    fecha_creacion  DATETIME2(0) NOT NULL CONSTRAINT df_cita_fecha DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT pk_cita          PRIMARY KEY (id_cita),
    CONSTRAINT fk_cita_paciente FOREIGN KEY (id_paciente) REFERENCES dbo.paciente (id_paciente),
    CONSTRAINT fk_cita_franja   FOREIGN KEY (id_franja)   REFERENCES dbo.franja (id_franja),
    CONSTRAINT ck_cita_estado   CHECK (estado IN ('CONFIRMADA','CANCELADA','ATENDIDA'))
);

-- Garantia de integridad: una franja solo puede tener UNA cita vigente.
-- Si dos pacientes reservan a la vez, el motor rechaza al segundo.
CREATE UNIQUE INDEX ux_cita_franja_vigente
    ON dbo.cita (id_franja)
    WHERE estado <> 'CANCELADA';

CREATE INDEX ix_cita_paciente ON dbo.cita (id_paciente);

/* ---------- Solicitudes de examenes ---------- */
CREATE TABLE dbo.solicitud (
    id_solicitud    INT           IDENTITY(1,1) NOT NULL,
    codigo          AS ('SOL-' + RIGHT('000000' + CAST(id_solicitud AS VARCHAR(10)), 6)) PERSISTED,
    id_cita         INT           NOT NULL,
    id_medico       INT           NOT NULL,   -- medico tratante elegido por el paciente
    estado          VARCHAR(20)   NOT NULL CONSTRAINT df_solicitud_estado DEFAULT ('PENDIENTE'),
    total           DECIMAL(10,2) NOT NULL CONSTRAINT df_solicitud_total DEFAULT (0),
    fecha_creacion  DATETIME2(0)  NOT NULL CONSTRAINT df_solicitud_fecha DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT pk_solicitud        PRIMARY KEY (id_solicitud),
    CONSTRAINT uq_solicitud_cita   UNIQUE (id_cita),
    CONSTRAINT fk_solicitud_cita   FOREIGN KEY (id_cita)   REFERENCES dbo.cita (id_cita),
    CONSTRAINT fk_solicitud_medico FOREIGN KEY (id_medico) REFERENCES dbo.medico (id_medico),
    CONSTRAINT ck_solicitud_estado CHECK (estado IN ('PENDIENTE','EN_PROCESO','RESULTADOS_LISTOS','REVISADA')),
    CONSTRAINT ck_solicitud_total  CHECK (total >= 0)
);

CREATE UNIQUE INDEX ux_solicitud_codigo ON dbo.solicitud (codigo);
CREATE INDEX ix_solicitud_medico ON dbo.solicitud (id_medico);

CREATE TABLE dbo.detalle_solicitud (
    id_detalle       INT           IDENTITY(1,1) NOT NULL,
    id_solicitud     INT           NOT NULL,
    id_tipo_examen   SMALLINT      NOT NULL,
    precio_unitario  DECIMAL(10,2) NOT NULL,   -- precio congelado al reservar
    CONSTRAINT pk_detalle_solicitud   PRIMARY KEY (id_detalle),
    CONSTRAINT uq_detalle_examen      UNIQUE (id_solicitud, id_tipo_examen),
    CONSTRAINT fk_detalle_solicitud   FOREIGN KEY (id_solicitud)   REFERENCES dbo.solicitud (id_solicitud),
    CONSTRAINT fk_detalle_tipo_examen FOREIGN KEY (id_tipo_examen) REFERENCES dbo.tipo_examen (id_tipo_examen),
    CONSTRAINT ck_detalle_precio      CHECK (precio_unitario >= 0)
);

/* ---------- Resultados, observaciones y tratamientos ---------- */
CREATE TABLE dbo.resultado (
    id_resultado      INT           IDENTITY(1,1) NOT NULL,
    id_detalle        INT           NOT NULL,   -- un resultado por examen solicitado
    id_laboratorista  INT           NOT NULL,
    valor_numerico    DECIMAL(12,3) NULL,
    valor_texto       NVARCHAR(200) NULL,
    fuera_de_rango    BIT           NULL,       -- NULL si el examen no tiene rango numerico
    fecha_registro    DATETIME2(0)  NOT NULL CONSTRAINT df_resultado_fecha DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT pk_resultado         PRIMARY KEY (id_resultado),
    CONSTRAINT uq_resultado_detalle UNIQUE (id_detalle),
    CONSTRAINT fk_resultado_detalle FOREIGN KEY (id_detalle)       REFERENCES dbo.detalle_solicitud (id_detalle),
    CONSTRAINT fk_resultado_lab     FOREIGN KEY (id_laboratorista) REFERENCES dbo.laboratorista (id_laboratorista),
    CONSTRAINT ck_resultado_valor   CHECK (valor_numerico IS NOT NULL OR valor_texto IS NOT NULL)
);

CREATE TABLE dbo.observacion (
    id_observacion  INT            IDENTITY(1,1) NOT NULL,
    id_solicitud    INT            NOT NULL,
    id_medico       INT            NOT NULL,
    texto           NVARCHAR(1000) NOT NULL,
    fecha           DATETIME2(0)   NOT NULL CONSTRAINT df_observacion_fecha DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT pk_observacion        PRIMARY KEY (id_observacion),
    CONSTRAINT fk_observacion_sol    FOREIGN KEY (id_solicitud) REFERENCES dbo.solicitud (id_solicitud),
    CONSTRAINT fk_observacion_medico FOREIGN KEY (id_medico)    REFERENCES dbo.medico (id_medico)
);
CREATE INDEX ix_observacion_solicitud ON dbo.observacion (id_solicitud);

CREATE TABLE dbo.tratamiento (
    id_tratamiento  INT            IDENTITY(1,1) NOT NULL,
    id_solicitud    INT            NOT NULL,
    id_medico       INT            NOT NULL,
    diagnostico     NVARCHAR(500)  NOT NULL,
    indicaciones    NVARCHAR(2000) NOT NULL,
    fecha_inicio    DATE           NOT NULL,
    fecha_fin       DATE           NULL,
    estado          VARCHAR(12)    NOT NULL CONSTRAINT df_tratamiento_estado DEFAULT ('ACTIVO'),
    CONSTRAINT pk_tratamiento        PRIMARY KEY (id_tratamiento),
    CONSTRAINT fk_tratamiento_sol    FOREIGN KEY (id_solicitud) REFERENCES dbo.solicitud (id_solicitud),
    CONSTRAINT fk_tratamiento_medico FOREIGN KEY (id_medico)    REFERENCES dbo.medico (id_medico),
    CONSTRAINT ck_tratamiento_estado CHECK (estado IN ('ACTIVO','FINALIZADO')),
    CONSTRAINT ck_tratamiento_fechas CHECK (fecha_fin IS NULL OR fecha_fin >= fecha_inicio)
);
CREATE INDEX ix_tratamiento_solicitud ON dbo.tratamiento (id_solicitud);

/* ---------- Pagos ---------- */
CREATE TABLE dbo.pago (
    id_pago              INT           IDENTITY(1,1) NOT NULL,
    id_solicitud         INT           NOT NULL,
    monto                DECIMAL(10,2) NOT NULL,
    metodo               VARCHAR(20)   NOT NULL CONSTRAINT df_pago_metodo DEFAULT ('STRIPE'),
    referencia_externa   VARCHAR(100)  NULL,   -- identificador del intento de pago en Stripe
    estado               VARCHAR(12)   NOT NULL CONSTRAINT df_pago_estado DEFAULT ('PENDIENTE'),
    motivo_rechazo       NVARCHAR(200) NULL,
    fecha_creacion       DATETIME2(0)  NOT NULL CONSTRAINT df_pago_fecha DEFAULT (SYSUTCDATETIME()),
    fecha_actualizacion  DATETIME2(0)  NOT NULL CONSTRAINT df_pago_fecha_act DEFAULT (SYSUTCDATETIME()),
    CONSTRAINT pk_pago           PRIMARY KEY (id_pago),
    CONSTRAINT fk_pago_solicitud FOREIGN KEY (id_solicitud) REFERENCES dbo.solicitud (id_solicitud),
    CONSTRAINT ck_pago_monto     CHECK (monto > 0),
    CONSTRAINT ck_pago_metodo    CHECK (metodo IN ('STRIPE')),
    CONSTRAINT ck_pago_estado    CHECK (estado IN ('PENDIENTE','APROBADO','RECHAZADO'))
);

-- Una solicitud solo puede tener un pago aprobado (evita cobro doble).
CREATE UNIQUE INDEX ux_pago_aprobado
    ON dbo.pago (id_solicitud)
    WHERE estado = 'APROBADO';

-- Una referencia de Stripe no puede repetirse.
CREATE UNIQUE INDEX ux_pago_referencia
    ON dbo.pago (referencia_externa)
    WHERE referencia_externa IS NOT NULL;

CREATE INDEX ix_pago_solicitud ON dbo.pago (id_solicitud);

/* ---------- Notificaciones por correo (Brevo) ---------- */
CREATE TABLE dbo.notificacion (
    id_notificacion  INT           IDENTITY(1,1) NOT NULL,
    id_usuario       INT           NOT NULL,
    id_solicitud     INT           NULL,
    tipo             VARCHAR(20)   NOT NULL,
    asunto           NVARCHAR(200) NOT NULL,
    estado           VARCHAR(10)   NOT NULL CONSTRAINT df_notificacion_estado DEFAULT ('PENDIENTE'),
    intentos         INT           NOT NULL CONSTRAINT df_notificacion_intentos DEFAULT (0),
    proximo_intento  DATETIME2(0)  NOT NULL CONSTRAINT df_notificacion_proximo DEFAULT (SYSUTCDATETIME()),
    detalle_error    NVARCHAR(300) NULL,
    fecha_creacion   DATETIME2(0)  NOT NULL CONSTRAINT df_notificacion_fecha DEFAULT (SYSUTCDATETIME()),
    fecha_envio      DATETIME2(0)  NULL,
    CONSTRAINT pk_notificacion         PRIMARY KEY (id_notificacion),
    CONSTRAINT fk_notificacion_usuario FOREIGN KEY (id_usuario)   REFERENCES dbo.usuario (id_usuario),
    CONSTRAINT fk_notificacion_sol     FOREIGN KEY (id_solicitud) REFERENCES dbo.solicitud (id_solicitud),
    CONSTRAINT ck_notificacion_tipo    CHECK (tipo IN ('CITA_CONFIRMADA','PAGO_APROBADO','PAGO_RECHAZADO','RESULTADOS_LISTOS')),
    -- ENVIANDO: un notificador reclamo el correo y lo esta enviando (evita que dos lo envien a la vez).
    CONSTRAINT ck_notificacion_estado  CHECK (estado IN ('PENDIENTE','ENVIANDO','ENVIADA','ERROR')),
    CONSTRAINT ck_notificacion_intentos CHECK (intentos >= 0)
);
CREATE INDEX ix_notificacion_cola ON dbo.notificacion (estado, proximo_intento);
CREATE INDEX ix_notificacion_usuario ON dbo.notificacion (id_usuario);
GO

/* ---------- Auditoria: quien hizo que y cuando (se replica a MongoDB Atlas) ---------- */
CREATE TABLE dbo.auditoria (
    id_auditoria  BIGINT        IDENTITY(1,1) NOT NULL,
    fecha         DATETIME2(0)  NOT NULL CONSTRAINT df_auditoria_fecha DEFAULT (SYSUTCDATETIME()),
    id_usuario    INT           NULL,          -- sin clave foranea: el registro debe sobrevivir a cualquier cambio
    rol           VARCHAR(20)   NULL,
    accion        VARCHAR(40)   NOT NULL,
    entidad       VARCHAR(30)   NULL,
    id_entidad    INT           NULL,
    detalle       NVARCHAR(500) NULL,
    instancia     VARCHAR(30)   NULL,          -- que API atendio la peticion
    CONSTRAINT pk_auditoria PRIMARY KEY (id_auditoria)
);
CREATE INDEX ix_auditoria_fecha ON dbo.auditoria (fecha);

/* ---------- Cola de replicacion: "que fila cambio". La llenan los triggers de 06_replicacion.sql ---------- */
CREATE TABLE dbo.cola_replicacion (
    id_evento        BIGINT       IDENTITY(1,1) NOT NULL,
    tabla            VARCHAR(30)  NOT NULL,
    id_registro      BIGINT       NOT NULL,
    operacion        CHAR(1)      NOT NULL,        -- U: insertada o modificada, D: borrada
    estado           VARCHAR(10)  NOT NULL CONSTRAINT df_cola_estado DEFAULT ('PENDIENTE'),
    intentos         INT          NOT NULL CONSTRAINT df_cola_intentos DEFAULT (0),
    proximo_intento  DATETIME2(3) NOT NULL CONSTRAINT df_cola_proximo DEFAULT (SYSUTCDATETIME()),
    supabase_ok      BIT          NOT NULL CONSTRAINT df_cola_sb DEFAULT (0),   -- ya copiado a Supabase
    mongo_ok         BIT          NOT NULL CONSTRAINT df_cola_mg DEFAULT (0),   -- ya copiado a MongoDB
    detalle_error    NVARCHAR(300) NULL,
    fecha            DATETIME2(3) NOT NULL CONSTRAINT df_cola_fecha DEFAULT (SYSUTCDATETIME()),
    fecha_publicacion DATETIME2(3) NULL,               -- cuando Kafka confirmo el evento
    fecha_proceso    DATETIME2(3) NULL,                -- cuando ambos destinos lo aplicaron
    CONSTRAINT pk_cola_replicacion PRIMARY KEY (id_evento),
    CONSTRAINT ck_cola_operacion CHECK (operacion IN ('U','D')),
    -- PENDIENTE -> PROCESANDO (el publicador lo reclama) -> PUBLICADO (Kafka confirmo) -> OK (Supabase y MongoDB lo aplicaron)
    CONSTRAINT ck_cola_estado CHECK (estado IN ('PENDIENTE','PROCESANDO','PUBLICADO','OK','ERROR'))
);
CREATE INDEX ix_cola_pendientes ON dbo.cola_replicacion (estado, proximo_intento) INCLUDE (tabla, id_registro);
GO

/* ---------- Vista: resultados liberados al paciente ----------
   Un resultado solo es visible cuando la solicitud tiene un pago
   APROBADO (regla de negocio S5). Esta misma vista es la fuente de lo
   que se replica a Supabase para la contingencia (Fase III). */
CREATE OR ALTER VIEW dbo.v_resultado_liberado AS
SELECT  s.id_solicitud,
        s.codigo                AS codigo_solicitud,
        c.id_paciente,
        s.id_medico,
        te.id_tipo_examen,
        te.nombre               AS examen,
        te.unidad,
        te.valor_referencia_min,
        te.valor_referencia_max,
        r.valor_numerico,
        r.valor_texto,
        r.fuera_de_rango,
        r.fecha_registro
FROM    dbo.resultado r
JOIN    dbo.detalle_solicitud d ON d.id_detalle = r.id_detalle
JOIN    dbo.solicitud s         ON s.id_solicitud = d.id_solicitud
JOIN    dbo.cita c              ON c.id_cita = s.id_cita
JOIN    dbo.tipo_examen te      ON te.id_tipo_examen = d.id_tipo_examen
WHERE   EXISTS (SELECT 1 FROM dbo.pago p
                WHERE p.id_solicitud = s.id_solicitud AND p.estado = 'APROBADO');
GO
