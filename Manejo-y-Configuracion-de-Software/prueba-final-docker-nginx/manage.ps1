# ========================================
# SCRIPT DE UTILIDADES - net_mycs
# Ejecutar: .\manage.ps1 up|down|restart|logs|ps
# ========================================

param(
    [string]$command = "help"
)

function Show-Help {
    Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║     Docker Compose Manager - net_mycs                       ║" -ForegroundColor Cyan
    Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Uso: .\manage.ps1 [comando]" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Comandos disponibles:" -ForegroundColor Yellow
    Write-Host "  up              - Lanzar todos los contenedores" -ForegroundColor Green
    Write-Host "  down            - Detener todos los contenedores" -ForegroundColor Green
    Write-Host "  down-all        - Detener y eliminar volúmenes ⚠️" -ForegroundColor Red
    Write-Host "  restart         - Reiniciar todos los contenedores" -ForegroundColor Green
    Write-Host "  ps              - Ver estado de los contenedores" -ForegroundColor Green
    Write-Host "  logs            - Ver logs en tiempo real" -ForegroundColor Green
    Write-Host "  logs-mysql      - Ver logs de MySQL" -ForegroundColor Green
    Write-Host "  logs-moodle     - Ver logs de Moodle" -ForegroundColor Green
    Write-Host "  logs-wordpress  - Ver logs de WordPress" -ForegroundColor Green
    Write-Host "  logs-nginx      - Ver logs de Nginx" -ForegroundColor Green
    Write-Host "  exec-mysql      - Acceder a MySQL CLI" -ForegroundColor Green
    Write-Host "  exec-bash-moodle - Acceder a Bash en Moodle" -ForegroundColor Green
    Write-Host "  exec-bash-wp    - Acceder a Bash en WordPress" -ForegroundColor Green
    Write-Host "  health          - Verificar salud de los contenedores" -ForegroundColor Green
    Write-Host "  help            - Mostrar este mensaje" -ForegroundColor Green
    Write-Host ""
}

switch ($command) {
    "up" {
        Write-Host "🚀 Lanzando contenedores..." -ForegroundColor Green
        docker compose up -d
        Start-Sleep -Seconds 3
        Write-Host "✅ Contenedores lanzados" -ForegroundColor Green
        docker compose ps
    }
    
    "down" {
        Write-Host "🛑 Deteniendo contenedores..." -ForegroundColor Yellow
        docker compose down
        Write-Host "✅ Contenedores detenidos" -ForegroundColor Green
    }
    
    "down-all" {
        Write-Host "⚠️  ELIMINANDO VOLÚMENES Y CONTENEDORES..." -ForegroundColor Red
        docker compose down -v
        Write-Host "✅ Todo eliminado" -ForegroundColor Green
    }
    
    "restart" {
        Write-Host "🔄 Reiniciando contenedores..." -ForegroundColor Yellow
        docker compose restart
        Write-Host "✅ Contenedores reiniciados" -ForegroundColor Green
    }
    
    "ps" {
        Write-Host "📊 Estado de contenedores:" -ForegroundColor Cyan
        docker compose ps
    }
    
    "logs" {
        Write-Host "📝 Logs en tiempo real (Ctrl+C para salir)..." -ForegroundColor Yellow
        docker compose logs -f
    }
    
    "logs-mysql" {
        Write-Host "📝 Logs de MySQL..." -ForegroundColor Yellow
        docker compose logs -f mysql
    }
    
    "logs-moodle" {
        Write-Host "📝 Logs de Moodle..." -ForegroundColor Yellow
        docker compose logs -f moodle
    }
    
    "logs-wordpress" {
        Write-Host "📝 Logs de WordPress..." -ForegroundColor Yellow
        docker compose logs -f wordpress
    }
    
    "logs-nginx" {
        Write-Host "📝 Logs de Nginx..." -ForegroundColor Yellow
        docker compose logs -f proxy-nginx
    }
    
    "exec-mysql" {
        Write-Host "💾 Accediendo a MySQL..." -ForegroundColor Cyan
        docker compose exec mysql mysql -uroot -pSup3rS3cur3M00dleW0rdPr3ss2024!
    }
    
    "exec-bash-moodle" {
        Write-Host "🐚 Accediendo a Bash en Moodle..." -ForegroundColor Cyan
        docker compose exec moodle bash
    }
    
    "exec-bash-wp" {
        Write-Host "🐚 Accediendo a Bash en WordPress..." -ForegroundColor Cyan
        docker compose exec wordpress bash
    }
    
    "health" {
        Write-Host "💚 Estado de salud de contenedores:" -ForegroundColor Cyan
        docker compose ps --format="table {{.Names}}\t{{.State}}\t{{.Status}}"
    }
    
    "help" {
        Show-Help
    }
    
    default {
        Write-Host "❌ Comando no reconocido: $command" -ForegroundColor Red
        Write-Host ""
        Show-Help
    }
}
