variable "name_prefix" {
  type        = string
  description = "Prefijo de los recursos nuevos U3 (na-u3-cNN-aNNN)."
}

variable "region" {
  type        = string
  description = "Region de los widgets del panel."
}

variable "asg_name" {
  type        = string
  description = "Nombre del ASG monitoreado."
}

variable "alb_arn_suffix" {
  type        = string
  description = "Sufijo del ARN del ALB."
}

variable "tg_arn_suffix" {
  type        = string
  description = "Sufijo del ARN del Target Group."
}

variable "target_cpu_percent" {
  type        = number
  description = "Objetivo de CPU promedio de la politica (referencia del panel y de la alarma informativa)."
}

variable "base_capacity" {
  type        = number
  description = "Capacidad base esperada de destinos saludables."
}

variable "tags" {
  type        = map(string)
  description = "Etiquetas comunes que se aplican a los recursos."
}
