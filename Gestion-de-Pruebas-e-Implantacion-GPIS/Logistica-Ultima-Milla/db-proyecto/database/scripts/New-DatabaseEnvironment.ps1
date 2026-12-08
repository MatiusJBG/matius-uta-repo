[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$envPath = Join-Path $projectRoot '.env'
if (Test-Path -LiteralPath $envPath) { throw '.env ya existe; se conserva. No sobrescribir credenciales de un volumen existente.' }
function New-RandomSecret {
    $bytes = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    return ([BitConverter]::ToString($bytes)).Replace('-', '').ToLowerInvariant()
}
$content = @(
    'COMPOSE_PROJECT_NAME=logistica'
    'POSTGRES_IMAGE=postgres:18.6-alpine'
    'POSTGRES_PORT=5432'
    ('POSTGRES_PASSWORD=' + (New-RandomSecret))
    ('APP_PASSWORD=' + (New-RandomSecret))
    ('WORKER_PASSWORD=' + (New-RandomSecret))
    ('READONLY_PASSWORD=' + (New-RandomSecret))
) -join "`n"
[System.IO.File]::WriteAllText($envPath, $content + "`n", (New-Object System.Text.UTF8Encoding $false))
Write-Host 'Creado .env con credenciales aleatorias. No compartir ni versionar este archivo.'
