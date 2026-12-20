# Resumen del ensayo de falla A -> B (una sola captura). B se deduce de la actividad del grupo.
# Uso: . .\ex_vars.ps1 ; .\ex_resumen_falla.ps1 -A i-xxxxxxxx -Inicio "2026-12-19T16:00:00Z" -Ensayo "<id>"
param([Parameter(Mandatory)][string]$A, [Parameter(Mandatory)][string]$Inicio, [string]$Ensayo = "", [int]$Intentos = 60)
$ts = U; $f = "$d\E05_falla_$($ts -replace '[:\-]','').txt"; $ini = ([datetime]$Inicio).ToUniversalTime()
& {
  "== FALLA  ensayo=$Ensayo  A=$A  inicio=$Inicio  consulta=$ts"
  $act = (aws autoscaling describe-scaling-activities --auto-scaling-group-name $asg --region $r --max-items 20 --output json | ConvertFrom-Json).Activities | Where-Object { ([datetime]$_.StartTime).ToUniversalTime() -ge $ini }
  "-- Actividades del grupo desde el inicio:"
  foreach ($x in $act) { "   {0}Z {1} {2}" -f ([datetime]$x.StartTime).ToUniversalTime().ToString("HH:mm:ss"), $x.StatusCode, $x.Description
                          "        causa: " + $x.Cause.Substring(0, [math]::Min(140, $x.Cause.Length)) }
  $lan = $act | Where-Object { $_.Description -like "Launching*" } | Select-Object -First 1
  $B = if ($lan) { ([regex]"i-[0-9a-f]+").Match($lan.Description).Value } else { "" }
  "-- A (retirada)=$A   B (sustituta)=$B"
  "-- Instancias y destinos ahora:"
  aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $asg --region $r --query "AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,LifecycleState,HealthStatus]" --output text
  aws elbv2 describe-target-health --target-group-arn $tg --region $r --query "TargetHealthDescriptions[].[Target.Id,TargetHealth.State]" --output text
  if (-not $B) { "-- No hay actividad Launching todavia: NO se puede identificar B. No concluir." }
  else {
    "-- /api/check por el ALB hasta que responda B (max $Intentos intentos):"
    $otras = 0; $ok = $false
    for ($i = 1; $i -le $Intentos; $i++) {
      $raw = curl.exe -s --max-time 5 -w "|%{http_code}" "http://$dns/api/check"
      if ($raw) { $k = $raw.LastIndexOf("|"); $code = $raw.Substring($k + 1)
        try { $j = $raw.Substring(0, $k) | ConvertFrom-Json } catch { $j = $null }
        if ($j -and $j.identity.instanceId -eq $B) {
          "   B respondio: http=$code instancia=$($j.identity.instanceId) zona=$($j.identity.availabilityZone) app=$($j.app_version) build=$($j.build) functional=$($j.functional) hora=$($j.response_utc)"
          $ok = $true; break } else { $otras++ } }
      Start-Sleep 2
    }
    "-- Respuestas de otras instancias antes de ver a B: $otras (no prueban a B)"
    if (-not $ok) { "-- NO se obtuvo respuesta de B en $Intentos intentos: registrar que falta y aplicar la contingencia." }
  }
} | Tee-Object -FilePath $f
