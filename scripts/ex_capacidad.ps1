# Observador de capacidad/salud/CPU. Una fila cada N s. Se consulta el proveedor, no el Portal.
# Uso (ventana aparte): . .\ex_vars.ps1 ; .\ex_capacidad.ps1 -out "$d\capacidad_<fase>.csv"
param([Parameter(Mandatory)][string]$out, [int]$cada = 15)
"utc,deseada,min,max,inservice,healthy,no_healthy,instancias,cpu_grupo_prom,cpu_dato_utc" | Out-File $out -Encoding ascii
while ($true) {
  $ts = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
  try {
    $a = (aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $asg --region $r --output json | ConvertFrom-Json).AutoScalingGroups[0]
    $h = (aws elbv2 describe-target-health --target-group-arn $tg --region $r --output json | ConvertFrom-Json).TargetHealthDescriptions
    $st = (Get-Date).ToUniversalTime().AddMinutes(-6).ToString("yyyy-MM-ddTHH:mm:ssZ")
    $m = aws cloudwatch get-metric-statistics --namespace AWS/EC2 --metric-name CPUUtilization --dimensions "Name=AutoScalingGroupName,Value=$asg" --start-time $st --end-time $ts --period 60 --statistics Average --region $r --output json | ConvertFrom-Json
    $p = @($m.Datapoints | Sort-Object { [datetime]$_.Timestamp }) | Select-Object -Last 1
    $cpu = ""; $cts = ""
    if ($p) { $cpu = [math]::Round($p.Average, 2); $cts = ([datetime]$p.Timestamp).ToUniversalTime().ToString("HH:mm:ss") + "Z" }
    $ins = (@($a.Instances | ForEach-Object { "$($_.InstanceId)=$($_.LifecycleState)/$($_.HealthStatus)/v$($_.LaunchTemplate.Version)" }) -join ";")
    $nIn = @($a.Instances | Where-Object { $_.LifecycleState -eq "InService" }).Count
    $nH  = @($h | Where-Object { $_.TargetHealth.State -eq "healthy" }).Count
    $nU  = @($h | Where-Object { $_.TargetHealth.State -ne "healthy" }).Count
    Add-Content $out "$ts,$($a.DesiredCapacity),$($a.MinSize),$($a.MaxSize),$nIn,$nH,$nU,$ins,$cpu,$cts" -Encoding ascii
  } catch { Add-Content $out "$ts,ERROR_CONSULTA,,,,,,,," -Encoding ascii }
  Start-Sleep -Seconds $cada
}
