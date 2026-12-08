# ========================================
# Script para Configurar Hosts y Reiniciar Contenedores
# ========================================
# EJECUTAR COMO ADMINISTRADOR
# Click derecho > "Ejecutar con PowerShell" > Seleccionar "Sí" en UAC
# ========================================

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Configuración del Proxy NGINX" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Verificar si se ejecuta como administrador
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host "ERROR: Este script requiere permisos de administrador" -ForegroundColor Red
    Write-Host "Click derecho en el archivo > 'Ejecutar con PowerShell' > Aceptar UAC" -ForegroundColor Yellow
    Write-Host ""
    Read-Host "Presiona Enter para salir"
    exit 1
}

# ========================================
# PASO 1: Configurar archivo hosts
# ========================================
Write-Host "[1/4] Configurando archivo hosts..." -ForegroundColor Yellow

$hostsPath = "C:\Windows\System32\drivers\etc\hosts"
$hostsContent = Get-Content $hostsPath

# Verificar si ya existen las entradas
$needsUpdate = $false
if (-not ($hostsContent -match "moodle.local")) {
    $needsUpdate = $true
}

if ($needsUpdate) {
    Write-Host "  → Agregando entradas al archivo hosts..." -ForegroundColor Gray
    
    $newEntries = @"

# Docker Proxy Configuration - net_mycs
127.0.0.1 moodle.local
127.0.0.1 wordpress.local
127.0.0.1 phpmyadmin.local
"@
    
    Add-Content -Path $hostsPath -Value $newEntries
    Write-Host "  ✓ Entradas agregadas correctamente" -ForegroundColor Green
} else {
    Write-Host "  ✓ Las entradas ya existen en el archivo hosts" -ForegroundColor Green
}

Write-Host ""

# ========================================
# PASO 2: Detener contenedores
# ========================================
Write-Host "[2/4] Deteniendo contenedores con configuración anterior..." -ForegroundColor Yellow

$services = @("proxy-nginx", "phpmyadmin", "wordpress", "moodle", "mysql")

foreach ($service in $services) {
    Write-Host "  → Deteniendo $service..." -ForegroundColor Gray
    Set-Location "$PSScriptRoot\$service"
    docker-compose down 2>$null
}

Write-Host "  ✓ Contenedores detenidos" -ForegroundColor Green
Write-Host ""

# ========================================
# PASO 3: Iniciar contenedores con nueva configuración
# ========================================
Write-Host "[3/4] Iniciando contenedores con nueva configuración..." -ForegroundColor Yellow

# Iniciar en orden correcto (dependencias primero)
$startOrder = @("mysql", "moodle", "wordpress", "phpmyadmin", "proxy-nginx")

foreach ($service in $startOrder) {
    Write-Host "  → Iniciando $service..." -ForegroundColor Gray
    Set-Location "$PSScriptRoot\$service"
    docker-compose up -d
    
    if ($service -eq "mysql") {
        Write-Host "    Esperando a que MySQL esté listo..." -ForegroundColor Gray
        Start-Sleep -Seconds 10
    } elseif ($service -in @("moodle", "wordpress", "phpmyadmin")) {
        Start-Sleep -Seconds 3
    }
}

Set-Location $PSScriptRoot
Write-Host "  ✓ Contenedores iniciados" -ForegroundColor Green
Write-Host ""

# ========================================
# PASO 4: Verificar estado
# ========================================
Write-Host "[4/4] Verificando estado de contenedores..." -ForegroundColor Yellow
Write-Host ""

docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" --filter "network=net_mycs"

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "✓ CONFIGURACIÓN COMPLETADA" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Puedes acceder a los servicios en:" -ForegroundColor White
Write-Host "  • Moodle:      http://moodle.local" -ForegroundColor Cyan
Write-Host "  • WordPress:   http://wordpress.local" -ForegroundColor Cyan
Write-Host "  • phpMyAdmin:  http://phpmyadmin.local" -ForegroundColor Cyan
Write-Host ""
Write-Host "Nota: Los puertos directos (8081, 8082, 8083) ya NO funcionan" -ForegroundColor Yellow
Write-Host "      Todo el tráfico pasa ahora por el proxy NGINX" -ForegroundColor Yellow
Write-Host ""

Read-Host "Presiona Enter para cerrar"
