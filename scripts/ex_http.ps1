# Observador HTTP independiente: una peticion cada N s al ALB (timeout 5 s, sin reintentos).
# Uso (ventana aparte, minimizada): . .\ex_vars.ps1 ; .\ex_http.ps1 -dns $dns -out "$d\http_<fase>.csv"
# Detener con Ctrl+C. NO borres los errores: son evidencia.
param([Parameter(Mandatory)][string]$dns, [Parameter(Mandatory)][string]$out, [int]$cada = 2)
"utc,http,instancia,az,app_version,build,functional" | Out-File $out -Encoding ascii
while ($true) {
  $ts  = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
  $raw = curl.exe -s --max-time 5 -w "|%{http_code}" "http://$dns/api/check" 2>$null
  if (-not $raw) { Add-Content $out "$ts,ERR,,,,," -Encoding ascii }
  else {
    $i = $raw.LastIndexOf("|"); $code = $raw.Substring($i + 1); $body = $raw.Substring(0, $i)
    try { $j = $body | ConvertFrom-Json
          Add-Content $out "$ts,$code,$($j.identity.instanceId),$($j.identity.availabilityZone),$($j.app_version),$($j.build),$($j.functional)" -Encoding ascii }
    catch { Add-Content $out "$ts,$code,,,,," -Encoding ascii }
  }
  Start-Sleep -Seconds $cada
}
