# Comprobacion posterior a la limpieza. Una consulta fallida NO se informa como 0.
# Uso: . .\ex_vars.ps1 ; .\ex_limpieza.ps1
$ts = U; $f = "$d\E07_limpieza_$($ts -replace '[:\-]','').txt"
function N($label, [scriptblock]$cmd) {
  $v = & $cmd 2>&1
  if ($LASTEXITCODE -ne 0) { "{0,-48} ERROR DE CONSULTA (no equivale a 0)" -f $label } else { "{0,-48} {1}" -f $label, $v }
}
& {
  "== LIMPIEZA - COMPROBACION POSTERIOR  consulta=$ts"
  N "ASG a005 (esperado 0):"             { aws autoscaling describe-auto-scaling-groups --region $r --query "length(AutoScalingGroups[?contains(AutoScalingGroupName,'a005')])" --output text }
  N "Launch templates a005 (esperado 0):" { aws ec2 describe-launch-templates --region $r --query "length(LaunchTemplates[?contains(LaunchTemplateName,'a005')])" --output text }
  N "ALB a005 (esperado 0):"              { aws elbv2 describe-load-balancers --region $r --query "length(LoadBalancers[?contains(LoadBalancerName,'a005')])" --output text }
  N "Target groups a005 (esperado 0):"    { aws elbv2 describe-target-groups --region $r --query "length(TargetGroups[?contains(TargetGroupName,'a005')])" --output text }
  N "Alarmas TargetTracking (esperado 0):" { aws cloudwatch describe-alarms --alarm-name-prefix TargetTracking- --region $r --query "length(MetricAlarms)" --output text }
  N "Alarmas na-u3 (esperado 0):"         { aws cloudwatch describe-alarms --alarm-name-prefix na-u3 --region $r --query "length(MetricAlarms)" --output text }
  N "Paneles na-u3 (esperado 0):"         { aws cloudwatch list-dashboards --dashboard-name-prefix na-u3 --region $r --query "length(DashboardEntries)" --output text }
  N "EC2 no terminadas us-east-1 (esp. 0):" { aws ec2 describe-instances --region us-east-1 --filters "Name=instance-state-name,Values=pending,running,stopping,stopped,shutting-down" --query "length(Reservations[].Instances[])" --output text }
  N "EC2 no terminadas us-west-2 (esp. 0):" { aws ec2 describe-instances --region us-west-2 --filters "Name=instance-state-name,Values=pending,running,stopping,stopped,shutting-down" --query "length(Reservations[].Instances[])" --output text }
  N "NAT gateways activos (esperado 0):"  { aws ec2 describe-nat-gateways --region $r --filter "Name=state,Values=pending,available" --query "length(NatGateways)" --output text }
  N "IP elasticas (esperado 0):"          { aws ec2 describe-addresses --region $r --query "length(Addresses)" --output text }
  N "VPC no predeterminadas (esperado 0):" { aws ec2 describe-vpcs --region $r --filters "Name=isDefault,Values=false" --query "length(Vpcs)" --output text }
  $acct = aws sts get-caller-identity --query Account --output text
  $b = "na-u3-c01-a005-coord-$acct"
  $res = aws s3api head-bucket --bucket $b 2>&1
  if ($LASTEXITCODE -eq 0) { "{0,-48} EXISTE (documentar motivo)" -f "Bucket de coordinacion:" }
  elseif ("$res" -match "404|Not Found|NoSuchBucket") { "{0,-48} no existe (404)" -f "Bucket de coordinacion:" }
  else { "{0,-48} ERROR DE CONSULTA (no equivale a ausencia)" -f "Bucket de coordinacion:" }
} | Tee-Object -FilePath $f
