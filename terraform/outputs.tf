output "name_prefix" {
  description = "Prefijo heredado de U2 para red, ALB, Launch Template y ASG."
  value       = local.name_prefix
}

output "u3_prefix" {
  description = "Prefijo de los recursos nuevos de U3 (na-u3-cNN-aNNN)."
  value       = local.u3_prefix
}

output "student" {
  description = "Identificador de alumno (aNNN)."
  value       = local.student
}

output "portal_version" {
  description = "Version funcional del Portal configurada en el codigo."
  value       = var.portal_version
}

output "build_ref" {
  description = "Referencia del artefacto desplegado."
  value       = var.build_ref
}

output "vpc_id" {
  description = "ID de la VPC."
  value       = module.network.vpc_id
}

output "vpc_cidr" {
  description = "CIDR de la VPC (10.X.0.0/16)."
  value       = local.vpc_cidr
}

output "subnet_ids" {
  description = "IDs de las subredes A y B."
  value       = module.network.subnet_ids
}

output "subnet_cidrs" {
  description = "CIDR de las subredes A y B."
  value       = { for k, s in local.subnets : k => s.cidr }
}

output "alb_dns_name" {
  description = "DNS del ALB: endpoint de servicio del Portal."
  value       = module.alb.dns_name
}

output "portal_url" {
  description = "URL HTTP del Portal detras del ALB."
  value       = "http://${module.alb.dns_name}"
}

output "target_group_arn" {
  description = "ARN del Target Group."
  value       = module.alb.target_group_arn
}

output "health_check_path" {
  description = "Ruta de salud del Target Group (definida por el paquete del Portal)."
  value       = module.alb.health_check_path
}

output "asg_name" {
  description = "Nombre del Auto Scaling Group (controlador de escalamiento y reemplazo)."
  value       = module.compute.asg_name
}

output "asg_min_size" {
  description = "Capacidad minima del ASG."
  value       = var.asg_min_size
}

output "asg_max_size" {
  description = "Capacidad maxima del ASG."
  value       = var.max_capacity
}

output "scaling_policy_name" {
  description = "Politica de target tracking sobre CPU promedio del grupo."
  value       = module.compute.scaling_policy_name
}

output "launch_template_id" {
  description = "ID de la Launch Template."
  value       = module.compute.launch_template_id
}

output "launch_template_version" {
  description = "Version numerada de la Launch Template usada por el ASG."
  value       = module.compute.launch_template_version
}

output "ami_id" {
  description = "AMI fija utilizada."
  value       = local.ami_id
}

output "coord_bucket" {
  description = "Bucket privado de coordinacion de ensayos del Portal."
  value       = module.coordination.bucket_name
}

output "coord_prefix" {
  description = "Prefijo de control compartido por todas las instancias."
  value       = local.coord_prefix
}

output "dashboard_name" {
  description = "Panel CloudWatch de la solucion."
  value       = module.monitoring.dashboard_name
}

output "user_data_encoded_bytes" {
  description = "Caracteres del user data comprimido (gzip) y en Base64; el maximo de EC2 es 16384 bytes sin codificar (21844 caracteres Base64)."
  value       = length(base64gzip(file("${path.module}/templates/user_data_u3.sh.tpl")))
}
