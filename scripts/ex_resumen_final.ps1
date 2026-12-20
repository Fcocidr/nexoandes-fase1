# Verificacion final de la actualizacion: version et y build en TODAS las instancias que atienden.
# Uso: . .\ex_vars.ps1 ; .\ex_resumen_final.ps1 -VersionEsperada et -BuildEsperado et-1
param([Parameter(Mandatory)][string]$VersionEsperada, [Parameter(Mandatory)][string]$BuildEsperado, [int]$Intentos = 30)
$ts = U; $f = "$d\E03_final_$($ts -replace '[:\-]','').txt"
& {
  "== ESTADO FINAL ACTUALIZACION  consulta=$ts  esperado: app_version=$VersionEsperada build=$BuildEsperado"
  "-- Plantilla (ultima version):"
  aws ec2 describe-launch-templates --launch-template-names $lt --region $r --query "LaunchTemplates[0].[LaunchTemplateName,LatestVersionNumber]" --output text
  "-- Grupo (min/deseada/max, version de plantilla del ASG):"
  aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $asg --region $r --query "AutoScalingGroups[0].[MinSize,DesiredCapacity,MaxSize,LaunchTemplate.Version]" --output text
  "-- Instancias (id, zona, estado, salud, version de plantilla):"
  aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $asg --region $r --query "AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,LifecycleState,HealthStatus,LaunchTemplate.Version]" --output text
  "-- Destinos del ALB:"
  aws elbv2 describe-target-health --target-group-arn $tg --region $r --query "TargetHealthDescriptions[].[Target.Id,TargetHealth.State]" --output text
  "-- /api/check por el ALB ($Intentos intentos; instancias distintas que respondieron):"
  $vistas = @{}
  1..$Intentos | ForEach-Object {
    $raw = curl.exe -s --max-time 5 "http://$dns/api/check"
    try { $j = $raw | ConvertFrom-Json
      $k = "$($j.identity.instanceId) $($j.identity.availabilityZone) app=$($j.app_version) build=$($j.build) pkg=$($j.package_version) functional=$($j.functional)"
      $vistas[$k] = 1 + [int]$vistas[$k] } catch { $vistas["SIN RESPUESTA VALIDA"] = 1 + [int]$vistas["SIN RESPUESTA VALIDA"] }
    Start-Sleep -Milliseconds 700
  }
  $vistas.GetEnumerator() | ForEach-Object { "   x$($_.Value)  $($_.Key)" }
} | Tee-Object -FilePath $f
