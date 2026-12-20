# Resumen compacto del ensayo de demanda (una sola captura). Hora de inicio de la carga en UTC.
# Uso: . .\ex_vars.ps1 ; .\ex_resumen_demanda.ps1 -Inicio "2026-12-19T15:00:00Z" -Ensayo "<id del Portal>"
param([Parameter(Mandatory)][string]$Inicio, [string]$Ensayo = "")
$ts = U; $f = "$d\E04_demanda_$($ts -replace '[:\-]','').txt"; $ini = ([datetime]$Inicio).ToUniversalTime()
& {
  "== DEMANDA  ensayo=$Ensayo  carga_inicio=$Inicio  consulta=$ts"
  "-- Politica (nombre, objetivo CPU %, calentamiento s):"
  aws autoscaling describe-policies --auto-scaling-group-name $asg --region $r --query "ScalingPolicies[].[PolicyName,TargetTrackingConfiguration.TargetValue,EstimatedInstanceWarmup]" --output text
  $st = $ini.AddMinutes(-2).ToString("yyyy-MM-ddTHH:mm:ssZ")
  $m = aws cloudwatch get-metric-statistics --namespace AWS/EC2 --metric-name CPUUtilization --dimensions "Name=AutoScalingGroupName,Value=$asg" --start-time $st --end-time $ts --period 60 --statistics Average --region $r --output json | ConvertFrom-Json
  $pts = @($m.Datapoints | Sort-Object { [datetime]$_.Timestamp })
  $pts | ForEach-Object { "{0},{1}" -f ([datetime]$_.Timestamp).ToUniversalTime().ToString("HH:mm:ss"), $_.Average } | Out-File "$d\cpu_grupo_$($ts -replace '[:\-]','').csv" -Encoding ascii
  if ($pts.Count) {
    $mx = $pts | Sort-Object Average -Descending | Select-Object -First 1
    $ul = $pts | Select-Object -Last 1
    "-- CPU media del grupo (AWS/EC2, Average, 60 s): maximo {0:N2}% (dato de {1}Z) | ultimo {2:N2}% (dato de {3}Z) | muestras={4}" -f $mx.Average, ([datetime]$mx.Timestamp).ToUniversalTime().ToString("HH:mm"), $ul.Average, ([datetime]$ul.Timestamp).ToUniversalTime().ToString("HH:mm"), $pts.Count
  } else { "-- CPU: sin datos en la ventana (un intervalo sin datos NO equivale a 0)" }
  "-- Actividades del grupo desde el inicio (hora, estado, descripcion / causa):"
  $act = (aws autoscaling describe-scaling-activities --auto-scaling-group-name $asg --region $r --max-items 20 --output json | ConvertFrom-Json).Activities | Where-Object { ([datetime]$_.StartTime).ToUniversalTime() -ge $ini }
  foreach ($x in $act) { "   {0}Z {1} {2}" -f ([datetime]$x.StartTime).ToUniversalTime().ToString("HH:mm:ss"), $x.StatusCode, $x.Description
                          "        causa: " + $x.Cause.Substring(0, [math]::Min(150, $x.Cause.Length)) }
  "-- Alarmas de la politica (alta/baja, estado, ultimo cambio UTC):"
  aws cloudwatch describe-alarms --alarm-name-prefix "TargetTracking-$asg" --region $r --query "MetricAlarms[].[AlarmName,StateValue,StateUpdatedTimestamp]" --output text | ForEach-Object { $_ -replace "TargetTracking-$asg-", "" }
  "-- Capacidad ahora (min/deseada/max) y destinos:"
  aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $asg --region $r --query "AutoScalingGroups[0].[MinSize,DesiredCapacity,MaxSize]" --output text
  aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $asg --region $r --query "AutoScalingGroups[0].Instances[].[InstanceId,LifecycleState,HealthStatus]" --output text
  aws elbv2 describe-target-health --target-group-arn $tg --region $r --query "TargetHealthDescriptions[].[Target.Id,TargetHealth.State]" --output text
} | Tee-Object -FilePath $f
