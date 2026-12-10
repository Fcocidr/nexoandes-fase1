output "dns_name" {
  description = "DNS del ALB."
  value       = aws_lb.this.dns_name
}

output "arn" {
  description = "ARN del ALB."
  value       = aws_lb.this.arn
}

output "arn_suffix" {
  description = "Sufijo del ARN del ALB (dimension LoadBalancer de CloudWatch)."
  value       = aws_lb.this.arn_suffix
}

output "target_group_arn" {
  description = "ARN del Target Group."
  value       = aws_lb_target_group.portal.arn
}

output "target_group_arn_suffix" {
  description = "Sufijo del ARN del Target Group (dimension TargetGroup de CloudWatch)."
  value       = aws_lb_target_group.portal.arn_suffix
}

output "health_check_path" {
  description = "Ruta de salud configurada en el Target Group."
  value       = aws_lb_target_group.portal.health_check[0].path
}
