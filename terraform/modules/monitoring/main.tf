# Alarmas informativas: no ejecutan acciones. Las acciones automaticas son la politica de
# target tracking (sus alarmas las crea el servicio) y la salud ELB del ASG.
resource "aws_cloudwatch_metric_alarm" "cpu_alta_info" {
  alarm_name          = "${var.name_prefix}-aws-info-cpu-alta"
  alarm_description   = "Informativa: CPU promedio del grupo sobre el objetivo de la politica (3 de 3 muestras de 1 min)."
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  dimensions          = { AutoScalingGroupName = var.asg_name }
  statistic           = "Average"
  period              = 60
  evaluation_periods  = 3
  datapoints_to_alarm = 3
  threshold           = var.target_cpu_percent
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "missing"

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "destinos_no_saludables_info" {
  alarm_name          = "${var.name_prefix}-aws-info-destinos-no-saludables"
  alarm_description   = "Informativa: hay destinos no saludables en el Target Group (UnHealthyHostCount mayor que 0)."
  namespace           = "AWS/ApplicationELB"
  metric_name         = "UnHealthyHostCount"
  dimensions          = { TargetGroup = var.tg_arn_suffix, LoadBalancer = var.alb_arn_suffix }
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "missing"

  tags = var.tags
}

resource "aws_cloudwatch_metric_alarm" "destinos_bajo_base_info" {
  alarm_name          = "${var.name_prefix}-aws-info-destinos-bajo-base"
  alarm_description   = "Informativa: destinos saludables por debajo de la capacidad base. Un dato ausente cuenta como incumplimiento, no como salud."
  namespace           = "AWS/ApplicationELB"
  metric_name         = "HealthyHostCount"
  dimensions          = { TargetGroup = var.tg_arn_suffix, LoadBalancer = var.alb_arn_suffix }
  statistic           = "Minimum"
  period              = 60
  evaluation_periods  = 1
  threshold           = var.base_capacity
  comparison_operator = "LessThanThreshold"
  treat_missing_data  = "breaching"

  tags = var.tags
}

resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.name_prefix}-aws-panel"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "text"
        x      = 0
        y      = 0
        width  = 24
        height = 2
        properties = {
          markdown = "**Panel NexoAndes U3.** Fuentes: CloudWatch AWS/EC2 (CPU promedio del grupo, 60 s con monitoreo detallado), AWS/AutoScaling (capacidad, 60 s) y AWS/ApplicationELB (destinos, 60 s). La hora de cada punto es la de su muestra; un dato ausente aparece como hueco y no equivale a cero ni a salud."
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 2
        width  = 12
        height = 6
        properties = {
          title   = "CPU promedio del grupo (%) y objetivo de la politica"
          region  = var.region
          view    = "timeSeries"
          stat    = "Average"
          period  = 60
          metrics = [["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", var.asg_name]]
          annotations = {
            horizontal = [{ label = "Objetivo", value = var.target_cpu_percent }]
          }
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 2
        width  = 12
        height = 6
        properties = {
          title  = "Capacidad del grupo (instancias)"
          region = var.region
          view   = "timeSeries"
          stat   = "Average"
          period = 60
          metrics = [
            ["AWS/AutoScaling", "GroupDesiredCapacity", "AutoScalingGroupName", var.asg_name],
            ["AWS/AutoScaling", "GroupInServiceInstances", "AutoScalingGroupName", var.asg_name],
            ["AWS/AutoScaling", "GroupMinSize", "AutoScalingGroupName", var.asg_name],
            ["AWS/AutoScaling", "GroupMaxSize", "AutoScalingGroupName", var.asg_name],
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 8
        width  = 12
        height = 6
        properties = {
          title  = "Destinos del Target Group (saludables y no saludables)"
          region = var.region
          view   = "timeSeries"
          stat   = "Maximum"
          period = 60
          metrics = [
            ["AWS/ApplicationELB", "HealthyHostCount", "TargetGroup", var.tg_arn_suffix, "LoadBalancer", var.alb_arn_suffix],
            ["AWS/ApplicationELB", "UnHealthyHostCount", "TargetGroup", var.tg_arn_suffix, "LoadBalancer", var.alb_arn_suffix],
          ]
        }
      },
      {
        type   = "alarm"
        x      = 12
        y      = 8
        width  = 12
        height = 6
        properties = {
          title = "Alarmas informativas"
          alarms = [
            aws_cloudwatch_metric_alarm.cpu_alta_info.arn,
            aws_cloudwatch_metric_alarm.destinos_no_saludables_info.arn,
            aws_cloudwatch_metric_alarm.destinos_bajo_base_info.arn,
          ]
        }
      },
    ]
  })
}
