# Lanza ambos observadores en ventanas minimizadas. Uso:
#   .\arrancar_u3.ps1 -Endpoint http://DNS-DEL-ALB -Etiqueta demanda
param(
    [Parameter(Mandatory = $true)][string]$Endpoint,
    [Parameter(Mandatory = $true)][string]$Etiqueta,
    [string]$Carpeta = "$env:USERPROFILE\Desktop\evidencias_u3"
)
New-Item $Carpeta -ItemType Directory -Force | Out-Null
$sello = [DateTime]::UtcNow.ToString("yyyyMMdd_HHmmss")
$aqui = Split-Path -Parent $MyInvocation.MyCommand.Path
$obs = Join-Path $Carpeta "observacion_u3_${Etiqueta}_$sello.csv"
$cap = Join-Path $Carpeta "capacidad_u3_${Etiqueta}_$sello.csv"
Start-Process powershell -WindowStyle Minimized -ArgumentList "-NoExit", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $aqui "observador_u3.ps1"), "-Endpoint", $Endpoint, "-Etiqueta", $Etiqueta, "-Salida", $obs
Start-Process powershell -WindowStyle Minimized -ArgumentList "-NoExit", "-ExecutionPolicy", "Bypass", "-File", (Join-Path $aqui "capacidad_u3.ps1"), "-Etiqueta", $Etiqueta, "-Salida", $cap
"Observadores iniciados (UTC $sello). Archivos:"
$obs
$cap
