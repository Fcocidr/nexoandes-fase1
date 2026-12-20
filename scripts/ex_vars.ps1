# Uso: . .\ex_vars.ps1   (con el punto inicial, en la misma ventana donde trabajas)
# Resultado esperado: una linea "asg=... tg=... dns=..." con valores reales.
$r   = "us-east-1"
$asg = "na-u2-c01-a005-aws-asg"
$lt  = "na-u2-c01-a005-aws-lt"
$pol = "na-u3-c01-a005-aws-cpu-tt"
$d   = "C:\Users\Fco\evidencias_examen"
New-Item -ItemType Directory -Force $d | Out-Null
function U { (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ") }
$tg  = aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $asg --region $r --query "AutoScalingGroups[0].TargetGroupARNs[0]" --output text
$dns = aws elbv2 describe-load-balancers --region $r --query "LoadBalancers[?contains(LoadBalancerName,'a005')].DNSName | [0]" --output text
"asg=$asg"; "tg=$tg"; "dns=$dns"; "carpeta de evidencias=$d"
