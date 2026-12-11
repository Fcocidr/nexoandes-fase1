# Consulta independiente a AWS cada 30 s: capacidad, instancias, destinos, ultima actividad y CPU del grupo.
param(
    [Parameter(Mandatory = $true)][string]$Etiqueta,
    [string]$Asg = "na-u2-c01-a005-aws-asg",
    [string]$TargetGroup = "na-u2-c01-a005-aws-tg",
    [string]$Region = "us-east-1",
    [int]$IntervaloSeg = 30,
    [string]$Salida = ""
)

function Limpiar([string]$s) { return ($s -replace '[,"\r\n\t]', ' ').Trim() }

if (-not $Salida) {
    $Salida = "capacidad_u3_{0}_{1}.csv" -f $Etiqueta, ([DateTime]::UtcNow.ToString("yyyyMMdd_HHmmss"))
}
"utc,min,deseada,max,en_servicio,instancias,destinos_saludables,destinos_otros,destinos,cpu_grupo_pct,cpu_dato_utc,ultima_actividad,error" | Set-Content -Path $Salida -Encoding UTF8
Write-Host "Capacidad U3 [$Etiqueta] -> $Salida  (Ctrl+C para detener)"

$tgArn = (aws elbv2 describe-target-groups --names $TargetGroup --region $Region --query "TargetGroups[0].TargetGroupArn" --output text 2>&1) | Out-String
$tgArn = $tgArn.Trim()

while ($true) {
    $inicio = [DateTime]::UtcNow
    $stamp = $inicio.ToString("yyyy-MM-ddTHH:mm:ssZ")
    $err = ""; $min = ""; $des = ""; $max = ""; $enserv = 0; $ins = ""; $sal = 0; $otros = 0; $dest = ""; $cpu = ""; $cpuTs = ""; $act = ""

    $g = (aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $Asg --region $Region --query "AutoScalingGroups[0].[MinSize,DesiredCapacity,MaxSize]" --output text 2>&1) | Out-String
    if ($g -match "rror|xpired|enied|nvalid") { $err = Limpiar $g }
    else {
        $v = $g.Trim() -split "\s+"
        if ($v.Length -ge 3) { $min = $v[0]; $des = $v[1]; $max = $v[2] }

        $i = (aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names $Asg --region $Region --query "AutoScalingGroups[0].Instances[].[InstanceId,AvailabilityZone,LifecycleState,HealthStatus]" --output text 2>&1) | Out-String
        $lista = @()
        foreach ($l in ($i -split "`n")) {
            $c = $l.Trim() -split "\s+"
            if ($c.Length -ge 4) {
                $lista += ("{0}|{1}|{2}|{3}" -f $c[0], $c[1], $c[2], $c[3])
                if ($c[2] -eq "InService") { $enserv++ }
            }
        }
        $ins = $lista -join ";"

        $t = (aws elbv2 describe-target-health --target-group-arn $tgArn --region $Region --query "TargetHealthDescriptions[].[Target.Id,TargetHealth.State]" --output text 2>&1) | Out-String
        $dl = @()
        foreach ($l in ($t -split "`n")) {
            $c = $l.Trim() -split "\s+"
            if ($c.Length -ge 2) {
                $dl += ("{0}|{1}" -f $c[0], $c[1])
                if ($c[1] -eq "healthy") { $sal++ } else { $otros++ }
            }
        }
        $dest = $dl -join ";"

        $a = (aws autoscaling describe-scaling-activities --auto-scaling-group-name $Asg --region $Region --max-items 1 --query "Activities[0].[StartTime,StatusCode,Description]" --output text 2>&1) | Out-String
        if ($a -notmatch "rror|xpired|enied") { $act = Limpiar $a }

        $ini = $inicio.AddMinutes(-6).ToString("yyyy-MM-ddTHH:mm:ssZ")
        $fin = $inicio.ToString("yyyy-MM-ddTHH:mm:ssZ")
        $m = (aws cloudwatch get-metric-statistics --region $Region --namespace AWS/EC2 --metric-name CPUUtilization --dimensions "Name=AutoScalingGroupName,Value=$Asg" --start-time $ini --end-time $fin --period 60 --statistics Average --query "sort_by(Datapoints,&Timestamp)[-1].[Timestamp,Average]" --output text 2>&1) | Out-String
        if ($m -notmatch "rror|xpired|enied" -and $m.Trim() -ne "None") {
            $c = $m.Trim() -split "\s+"
            if ($c.Length -ge 2) { $cpuTs = $c[0]; $cpu = $c[1] }
        }
    }
    $linea = '{0},{1},{2},{3},{4},"{5}",{6},{7},"{8}",{9},{10},"{11}","{12}"' -f $stamp, $min, $des, $max, $enserv, $ins, $sal, $otros, $dest, $cpu, $cpuTs, $act, $err
    Add-Content -Path $Salida -Value $linea -Encoding UTF8
    $color = "Green"; if ($err) { $color = "Red" }
    Write-Host ("{0} min={1} deseada={2} max={3} enServicio={4} saludables={5} otros={6} cpu={7} {8}" -f $stamp, $min, $des, $max, $enserv, $sal, $otros, $cpu, $err) -ForegroundColor $color
    $resta = $IntervaloSeg - ([DateTime]::UtcNow - $inicio).TotalSeconds
    if ($resta -gt 0) { Start-Sleep -Milliseconds ([int]($resta * 1000)) }
}
