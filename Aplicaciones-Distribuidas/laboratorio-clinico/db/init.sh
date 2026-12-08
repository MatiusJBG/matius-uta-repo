#!/bin/bash
# Inicializa la base SOLO LOCAL (SQL Server en contenedor). Es idempotente:
# si la base lab_clinico ya existe no vuelve a ejecutar los scripts, porque
# 01_esquema.sql elimina y recrea las tablas.
set -euo pipefail

SQLCMD="/opt/mssql-tools18/bin/sqlcmd -C -I -b -S mssql -U sa -P ${MSSQL_SA_PASSWORD}"

EXISTE=$($SQLCMD -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name = 'lab_clinico'" | tr -d '[:space:]')

if [ "$EXISTE" = "0" ]; then
  echo "[init] creando base lab_clinico y ejecutando scripts 01, 02, 06 y 03"
  $SQLCMD -Q "CREATE DATABASE lab_clinico"
  # Azure SQL Database trae READ_COMMITTED_SNAPSHOT activado: los lectores no bloquean a los escritores.
  # El SQL Server local no, y eso causaba interbloqueos bajo carga que en Azure no existen.
  $SQLCMD -Q "ALTER DATABASE lab_clinico SET READ_COMMITTED_SNAPSHOT ON WITH ROLLBACK IMMEDIATE"
  for f in 01_esquema 02_procedimientos 06_replicacion 03_datos_prueba 07_experimento_concurrencia; do
    echo "[init] $f.sql"
    $SQLCMD -d lab_clinico -i "/scripts/$f.sql"
  done
else
  echo "[init] la base lab_clinico ya existe, no se vuelve a crear"
fi

echo "[init] usuario de la API"
$SQLCMD -v API_PASSWORD="${DB_PASSWORD}" -i /scripts/05_usuario_api_local.sql
echo "[init] listo"
