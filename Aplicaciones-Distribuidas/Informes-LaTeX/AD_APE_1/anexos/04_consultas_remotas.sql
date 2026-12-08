-- =====================================================================
-- 4. VERIFICACIÓN DE LA COMUNICACIÓN ENTRE SITIOS
--    Consultas remotas ejecutadas desde el Sitio B
-- =====================================================================

-- Consultar pacientes del Sitio A
SELECT * FROM [PRACTICA_A].[MEDICITY_A].[dbo].[PACIENTE_SA];

-- Consultar medicamentos del Sitio C
SELECT * FROM [PRACTICA_C].[MEDICITY_C].[dbo].[MEDICAMENTO_C];
