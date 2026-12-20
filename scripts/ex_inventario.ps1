# Inventario total de EC2 no terminadas (incluye pending y shutting-down) en las regiones usadas.
# Uso: . .\ex_vars.ps1 ; .\ex_inventario.ps1
param([string[]]$regiones = @("us-east-1","us-west-2"), [int]$limite = 6)
$ts = U
$f  = "$d\inventario_$($ts -replace '[:\-]','').txt"
& {
  "== INVENTARIO EC2  consulta=$ts"
  $total = 0
  foreach ($reg in $regiones) {
    $n = aws ec2 describe-instances --region $reg --filters "Name=instance-state-name,Values=pending,running,stopping,stopped,shutting-down" --query "length(Reservations[].Instances[])" --output text
    if ($LASTEXITCODE -ne 0) { "-- $reg : ERROR de consulta (no equivale a 0)"; continue }
    "-- EC2 no terminadas en $reg : $n"
    aws ec2 describe-instances --region $reg --filters "Name=instance-state-name,Values=pending,running,stopping,stopped,shutting-down" --query "Reservations[].Instances[].[InstanceId,InstanceType,State.Name,Placement.AvailabilityZone]" --output text
    $total += [int]$n
  }
  "-- TOTAL no terminadas: $total   (limite del curso: $limite)"
  "-- Grupos Auto Scaling con capacidad deseada > 0 (nombre, min, deseada, max):"
  foreach ($reg in $regiones) {
    $g = (aws autoscaling describe-auto-scaling-groups --region $reg --output json | ConvertFrom-Json).AutoScalingGroups | Where-Object { $_.DesiredCapacity -gt 0 }
    foreach ($x in @($g)) { if ($x) { "   $reg  $($x.AutoScalingGroupName)  $($x.MinSize)/$($x.DesiredCapacity)/$($x.MaxSize)" } }
  }
} | Tee-Object -FilePath $f
