variable "name_prefix" {
  type        = string
  description = "Prefijo comun (heredado de U2) para los nombres de la Launch Template y etiquetas."
}

variable "asg_name" {
  type        = string
  description = "Nombre estable del ASG; tambien es entrada del Portal (evita dependencias circulares)."
}

variable "policy_name" {
  type        = string
  description = "Nombre de la politica de escalamiento (recurso nuevo U3)."
}

variable "ami_id" {
  type        = string
  description = "ID de la AMI Ubuntu Server 24.04 LTS."
}

variable "instance_type" {
  type        = string
  description = "Tipo de instancia EC2."
}

variable "instance_profile_name" {
  type        = string
  description = "Perfil de instancia autorizado (LabInstanceProfile)."
}

variable "user_data" {
  type        = string
  description = "Bootstrap del Portal ya renderizado (sin codificar)."
}

variable "security_group_id" {
  type        = string
  description = "Security Group de las instancias."
}

variable "subnet_ids" {
  type        = list(string)
  description = "Subredes A y B donde se lanzan las instancias."
}

variable "target_group_arn" {
  type        = string
  description = "Target Group del ALB que recibe las instancias."
}

variable "min_size" {
  type        = number
  description = "Capacidad minima del grupo."
}

variable "initial_desired" {
  type        = number
  description = "Capacidad deseada inicial; luego la modifica el controlador."
}

variable "max_size" {
  type        = number
  description = "Capacidad maxima del grupo."
}

variable "target_cpu_percent" {
  type        = number
  description = "Objetivo de CPU promedio del grupo."
}

variable "warmup_seconds" {
  type        = number
  description = "Calentamiento de instancia para la politica."
}

variable "grace_seconds" {
  type        = number
  description = "Gracia de salud desde InService."
}

variable "detailed_monitoring" {
  type        = bool
  description = "Monitoreo detallado de EC2 (1 minuto)."
}

variable "tags" {
  type        = map(string)
  description = "Etiquetas comunes que se aplican a los recursos."
}
