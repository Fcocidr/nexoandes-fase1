# Reemplazo por "surge" con un UNICO controlador: nunca bajan de 2 destinos saludables.
# Requisito: el pipeline ya aplico la plantilla nueva (el ASG apunta a la version et).
# Uso: . .\ex_vars.ps1 ; .\ex_surge.ps1 -Log "$d\surge_log.txt"
# Opcional: -SuspenderPolitica suspende AlarmNotification durante el reemplazo (decidelo y declaralo ANTES).
param([Parameter(Mandatory)][string]$Log, [switch]$SuspenderPolitica, [int]$TimeoutSeg = 900)
function L($m) { $l = "$(U) $m"; $l; Add-Content $Log $l -Encoding ascii }
function Est {
  $g = (aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $asg --region $r --output json | ConvertFrom-Json).AutoScalingGroups[0]
  $h = (aws elbv2 describe-target-health --target-group-arn $tg --region $r --output json | ConvertFrom-Json).TargetHealthDescriptions
  [pscustomobject]@{ G = $g; Desired = $g.DesiredCapacity
    InSvc   = @($g.Instances | Where-Object { $_.LifecycleState -eq "InService" })
    Healthy = @($h | Where-Object { $_.TargetHealth.State -eq "healthy" }) }
}
function Lista($e) { (@($e.G.Instances | ForEach-Object { "$($_.InstanceId)=$($_.LifecycleState)/v$($_.LaunchTemplate.Version)" }) -join " ") }
function Esperar([scriptblock]$cond, $msg) {
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt $TimeoutSeg) {
    $e = Est
    if (& $cond $e) { return $e }
    Start-Sleep 15
  }
  L "TIMEOUT esperando: $msg. Detener y aplicar la contingencia declarada."
  throw "timeout: $msg"
}
$e = Est
$ver = $e.G.LaunchTemplate.Version
L "INICIO version objetivo de la plantilla=v$ver deseada=$($e.Desired) healthy=$($e.Healthy.Count) | $(Lista $e)"
if ($e.Healthy.Count -lt 2) { throw "Base no sana: menos de 2 destinos healthy. No se inicia." }
if ($SuspenderPolitica) {
  aws autoscaling suspend-processes --auto-scaling-group-name $asg --scaling-processes AlarmNotification --region $r
  L "Politica de escalamiento suspendida (AlarmNotification)"
}
try {
  $viejas = @($e.G.Instances | Where-Object { $_.LaunchTemplate.Version -ne $ver } | ForEach-Object { $_.InstanceId })
  L "Instancias a reemplazar: $($viejas -join ', ')"
  foreach ($old in $viejas) {
    L "Subir deseada a 3 antes de retirar $old"
    aws autoscaling set-desired-capacity --auto-scaling-group-name $asg --desired-capacity 3 --region $r | Out-Null
    $e = Esperar { param($x) $x.InSvc.Count -ge 3 -and $x.Healthy.Count -ge 3 } "3 InService y 3 healthy"
    L "3 sanas | $(Lista $e)"
    L "Retirar $old con decremento de capacidad"
    aws autoscaling terminate-instance-in-auto-scaling-group --instance-id $old --should-decrement-desired-capacity --region $r | Out-Null
    $e = Esperar { param($x) $x.Desired -eq 2 -and $x.InSvc.Count -eq 2 -and $x.Healthy.Count -ge 2 } "2 InService y 2 healthy tras retirar"
    L "OK tras retirar $old | $(Lista $e)"
  }
} finally {
  if ($SuspenderPolitica) {
    aws autoscaling resume-processes --auto-scaling-group-name $asg --scaling-processes AlarmNotification --region $r
    L "Politica de escalamiento reanudada"
  }
}
$e = Est
L "FIN deseada=$($e.Desired) inservice=$($e.InSvc.Count) healthy=$($e.Healthy.Count) | $(Lista $e)"
