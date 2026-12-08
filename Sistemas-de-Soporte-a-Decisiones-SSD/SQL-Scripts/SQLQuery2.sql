USE [AppDistribuidas_2026_DB];
GO

-- 1. Asegurar que el ID sea la Llave Primaria (si no lo definiste al crearla)
-- Nota: Si ya es PRIMARY KEY, puedes omitir esta instrucción.
ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT PK_Productos PRIMARY KEY (ID);
GO

-- 2. Evitar productos duplicados por nombre si hay peticiones concurrentes (estrés)
ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT UQ_Producto_Nombre UNIQUE (NOMBRE);
GO

-- 3. Control estricto de valores lógicos (Precios y Stocks no pueden ser negativos)
ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT CK_Producto_Precio CHECK (PRECIO > 0);
GO

ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT CK_Producto_Stock CHECK (STOCK >= 0);
GO


-- PARTE DE BORRADO SEGURO  --------------------------------------------------------------


CREATE OR ALTER PROCEDURE sp_EliminarProductoSeguro
    @IdProducto INT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;
        
        -- Verificar si el producto existe
        IF NOT EXISTS (SELECT 1 FROM [dbo].[PRODUCTOS] WITH (UPDLOCK, HOLDLOCK) WHERE ID = @IdProducto)
        BEGIN
            -- El punto y coma requerido por SQL Server
            ;THROW 50001, 'Error: El producto no existe o ya fue eliminado por otra petición.', 1;
        END

        -- Ejecutar la eliminación
        DELETE FROM [dbo].[PRODUCTOS] WHERE ID = @IdProducto;
        
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
            
        -- El punto y coma requerido por SQL Server
        ;THROW; 
    END CATCH
END;
GO


---------------- PROTECCION PARA EL INGRESO DE LOS DATOS ----------------

-- 1. Quitamos temporalmente la restricción que bloquea la columna
ALTER TABLE [dbo].[PRODUCTOS] DROP CONSTRAINT UQ_Producto_Nombre;
GO

-- 2. Ahora sí, aplicamos la regla de que no puede ser nulo
ALTER TABLE [dbo].[PRODUCTOS] ALTER COLUMN [NOMBRE] VARCHAR(100) NOT NULL;
GO

-- 3. Volvemos a colocar la protección de valores únicos
ALTER TABLE [dbo].[PRODUCTOS] ADD CONSTRAINT UQ_Producto_Nombre UNIQUE ([NOMBRE]);
GO

-- =======================================================================
-- PASO 2: REGLAS DE NEGOCIO Y VALORES LÓGICOS (CHECK)
-- Asegura que los números tengan sentido en la vida real.
-- =======================================================================

-- Control para evitar nombres que sean solo espacios en blanco
ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT CK_Producto_Nombre_Vacio CHECK (LEN(LTRIM(RTRIM([NOMBRE]))) > 0);
GO

-- Valor por defecto para el stock
ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT DF_Producto_Stock DEFAULT 0 FOR [STOCK];
GO

-- 2.1 El precio debe ser estrictamente mayor a cero.
ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT CK_Producto_Precio CHECK ([PRECIO] > 0);
GO

-- 2.2 El stock no puede ser negativo (protege contra errores de cálculo).
ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT CK_Producto_Stock CHECK ([STOCK] >= 0);
GO

-- 2.3 El nombre no puede ser una cadena de texto vacía o puros espacios.
-- LTRIM y RTRIM quitan los espacios de los lados para validar que haya texto real.
ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT CK_Producto_Nombre_Vacio CHECK (LEN(LTRIM(RTRIM([NOMBRE]))) > 0);
GO

-- =======================================================================
-- PASO 3: PROTECCIÓN CONTRA CONCURRENCIA (UNIQUE)
-- Si hay un error en el frontend y un usuario hace 10 clics por segundo 
-- en el botón "Guardar", esto evita que se creen 10 productos con el mismo nombre.
-- =======================================================================
ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT UQ_Producto_Nombre UNIQUE ([NOMBRE]);
GO

-- =======================================================================
-- PASO 4: VALORES POR DEFECTO (DEFAULT) - Opcional pero recomendado
-- Si la API omite enviar el stock inicial al crear un producto, 
-- la base de datos le asignará automáticamente un 0 en lugar de fallar.
-- =======================================================================
ALTER TABLE [dbo].[PRODUCTOS]
ADD CONSTRAINT DF_Producto_Stock DEFAULT 0 FOR [STOCK];
GO



-------- CONCURRENCIA ----------------------------------------
ALTER TABLE [dbo].[PRODUCTOS] 
ADD [Version] INT NOT NULL CONSTRAINT DF_Producto_Version DEFAULT 1;
GO