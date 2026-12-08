<#
.SYNOPSIS
    Trae al frente y maximiza una aplicacion BI (PBIDesktop, devenv, EXCEL, SSMS)
    antes de automatizar o capturar evidencias con windows-mcp.
.EXAMPLE
    .\bi_focus_app.ps1 -App PBIDesktop
    .\bi_focus_app.ps1 -App devenv -MinimizeBrowsers
#>
param(
    [Parameter(Mandatory=$true)]
    [ValidateSet("PBIDesktop","devenv","EXCEL","SSMS")]
    [string]$App,
    [switch]$MinimizeBrowsers
)

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class BiWinHelper {
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
}
"@

if ($MinimizeBrowsers) {
    Get-Process chrome, msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | ForEach-Object {
        [BiWinHelper]::ShowWindow($_.MainWindowHandle, 6) | Out-Null
    }
}

$proc = Get-Process -Name $App -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $proc) {
    Write-Error "No se encontro ventana activa para el proceso '$App'."
    exit 1
}

[BiWinHelper]::ShowWindow($proc.MainWindowHandle, 3) | Out-Null
[BiWinHelper]::SetForegroundWindow($proc.MainWindowHandle) | Out-Null
Write-Output ("Enfocado y maximizado: {0} (PID={1}, Title='{2}')" -f $proc.ProcessName, $proc.Id, $proc.MainWindowTitle)
