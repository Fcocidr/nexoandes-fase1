output "dashboard_name" {
  description = "Nombre del panel CloudWatch."
  value       = aws_cloudwatch_dashboard.main.dashboard_name
}

output "alarm_names" {
  description = "Alarmas informativas (sin acciones)."
  value = [
    aws_cloudwatch_metric_alarm.cpu_alta_info.alarm_name,
    aws_cloudwatch_metric_alarm.destinos_no_saludables_info.alarm_name,
    aws_cloudwatch_metric_alarm.destinos_bajo_base_info.alarm_name,
  ]
}
