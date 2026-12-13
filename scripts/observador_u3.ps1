# Observador HTTP independiente (corre en tu PC, fuera del entorno que puede fallar).
# Consulta /api/check cada 2 s sin cookies (asi se ve la distribucion entre instancias).
param(
    [Parameter(Mandatory = $true)][string]$Endpoint,
    [Parameter(Mandatory = $true)][string]$Etiqueta,
    [int]$IntervaloSeg = 2,
    [int]$TimeoutSeg = 4,
    [string]$Salida = ""
)

$Endpoint = $Endpoint.TrimEnd("/")
if (-not $Salida) {
    $Salida = "observacion_u3_{0}_{1}.csv" -f $Etiqueta, ([DateTime]::UtcNow.ToString("yyyyMMdd_HHmmss"))
}
"utc,http,ms,instance_id,functional,app_version,build,error" | Set-Content -Path $Salida -Encoding UTF8
$tmp = [System.IO.Path]::GetTempFileName()
Write-Host "Observador U3 [$Etiqueta] -> $Salida  (Ctrl+C para detener)"

while ($true) {
    $inicio = [DateTime]::UtcNow
    $stamp = $inicio.ToString("yyyy-MM-ddTHH:mm:ssZ")
    Remove-Item $tmp -ErrorAction SilentlyContinue
    $out = & curl.exe -s -m $TimeoutSeg -o $tmp -w "%{http_code} %{time_total}" "$Endpoint/api/check" 2>&1
    $code = "000"; $ms = ""; $id = ""; $fn = ""; $av = ""; $bd = ""; $err = ""
    $p = ("$out").Trim().Split(" ")
    if ($p.Length -ge 2) {
        $code = $p[0]
        try { $ms = [math]::Round([double]::Parse($p[1], [Globalization.CultureInfo]::InvariantCulture) * 1000) } catch { $ms = "" }
    }
    if (Test-Path $tmp) {
        $body = Get-Content $tmp -Raw -ErrorAction SilentlyContinue
        if ($body -and $body.TrimStart().StartsWith("{")) {
            try {
                $j = $body | ConvertFrom-Json
                $id = $j.identity.instanceId
                $fn = $j.functional
                $av = $j.app_version
                $bd = $j.build
            } catch { $err = "JSON no interpretable" }
        }
    }
    if ($code -eq "000") { $err = "sin respuesta o timeout" }
    elseif ($code -ne "200") { $err = "HTTP $code" }
    $linea = "{0},{1},{2},{3},{4},{5},{6},{7}" -f $stamp, $code, $ms, $id, $fn, $av, $bd, $err
    Add-Content -Path $Salida -Value $linea -Encoding UTF8
    if ($code -eq "200") { Write-Host $linea -ForegroundColor Green } else { Write-Host $linea -ForegroundColor Red }
    $resta = $IntervaloSeg - ([DateTime]::UtcNow - $inicio).TotalSeconds
    if ($resta -gt 0) { Start-Sleep -Milliseconds ([int]($resta * 1000)) }
}
