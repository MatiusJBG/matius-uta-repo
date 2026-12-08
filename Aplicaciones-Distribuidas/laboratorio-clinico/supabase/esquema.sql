-- Esquema de la base de CONTINGENCIA (Supabase / Postgres): copia de solo lectura de lo necesario para
-- consultar citas y resultados cuando Azure SQL no esta disponible.
--  * Sin claves foraneas a proposito: es un modelo de lectura y los cambios pueden llegar en cualquier orden.
--  * Sin tablas de seguridad (usuario, rol, permiso) ni contrasenas, y sin la referencia de pago de Stripe.
-- Se aplica igual en el contenedor local y en el proyecto de Supabase.

CREATE TABLE IF NOT EXISTS paciente (
    id_paciente INT PRIMARY KEY, id_usuario INT, cedula CHAR(10), nombres VARCHAR(80), apellidos VARCHAR(80),
    fecha_nacimiento DATE, telefono VARCHAR(20));
CREATE TABLE IF NOT EXISTS medico (
    id_medico INT PRIMARY KEY, id_usuario INT, nombres VARCHAR(80), apellidos VARCHAR(80),
    especialidad VARCHAR(80), registro_profesional VARCHAR(30));
CREATE TABLE IF NOT EXISTS tipo_examen (
    id_tipo_examen INT PRIMARY KEY, codigo VARCHAR(20), nombre VARCHAR(100), descripcion VARCHAR(300),
    unidad VARCHAR(20), valor_referencia_min NUMERIC(12,3), valor_referencia_max NUMERIC(12,3),
    precio NUMERIC(10,2), activo BOOLEAN);
CREATE TABLE IF NOT EXISTS franja (
    id_franja INT PRIMARY KEY, inicio TIMESTAMP(0), fin TIMESTAMP(0), activa BOOLEAN);
CREATE TABLE IF NOT EXISTS cita (
    id_cita INT PRIMARY KEY, id_paciente INT, id_franja INT, estado VARCHAR(12), fecha_creacion TIMESTAMP(0));
CREATE TABLE IF NOT EXISTS solicitud (
    id_solicitud INT PRIMARY KEY, codigo VARCHAR(20), id_cita INT, id_medico INT, estado VARCHAR(20),
    total NUMERIC(10,2), fecha_creacion TIMESTAMP(0));
CREATE TABLE IF NOT EXISTS detalle_solicitud (
    id_detalle INT PRIMARY KEY, id_solicitud INT, id_tipo_examen INT, precio_unitario NUMERIC(10,2));
CREATE TABLE IF NOT EXISTS resultado (
    id_resultado INT PRIMARY KEY, id_detalle INT, id_laboratorista INT, valor_numerico NUMERIC(12,3),
    valor_texto VARCHAR(200), fuera_de_rango BOOLEAN, fecha_registro TIMESTAMP(0));
CREATE TABLE IF NOT EXISTS observacion (
    id_observacion INT PRIMARY KEY, id_solicitud INT, id_medico INT, texto VARCHAR(1000), fecha TIMESTAMP(0));
CREATE TABLE IF NOT EXISTS tratamiento (
    id_tratamiento INT PRIMARY KEY, id_solicitud INT, id_medico INT, diagnostico VARCHAR(500),
    indicaciones VARCHAR(2000), fecha_inicio DATE, fecha_fin DATE, estado VARCHAR(12));
CREATE TABLE IF NOT EXISTS pago (
    id_pago INT PRIMARY KEY, id_solicitud INT, monto NUMERIC(10,2), metodo VARCHAR(20), estado VARCHAR(12),
    motivo_rechazo VARCHAR(200), fecha_creacion TIMESTAMP(0), fecha_actualizacion TIMESTAMP(0));

CREATE INDEX IF NOT EXISTS ix_cita_paciente ON cita (id_paciente);
CREATE INDEX IF NOT EXISTS ix_solicitud_cita ON solicitud (id_cita);
CREATE INDEX IF NOT EXISTS ix_solicitud_medico ON solicitud (id_medico);
CREATE INDEX IF NOT EXISTS ix_detalle_solicitud ON detalle_solicitud (id_solicitud);
CREATE INDEX IF NOT EXISTS ix_resultado_detalle ON resultado (id_detalle);
CREATE INDEX IF NOT EXISTS ix_pago_solicitud ON pago (id_solicitud);
