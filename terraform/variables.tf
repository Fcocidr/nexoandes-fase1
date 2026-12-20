variable "aws_region" {
  type        = string
  description = "Region de AWS autorizada para el laboratorio."
  default     = "us-east-1"
}

variable "x" {
  type        = number
  description = "Numero X del estudiante (1 a 254); define la VPC 10.X.0.0/16 y la identidad aNNN."

  validation {
    condition     = var.x >= 1 && var.x <= 254 && floor(var.x) == var.x
    error_message = "x debe ser un entero entre 1 y 254."
  }
}

variable "course" {
  type        = string
  description = "Codigo de curso con formato cNN (por ejemplo c01)."

  validation {
    condition     = can(regex("^c[0-9]{2}$", var.course))
    error_message = "course debe tener el formato cNN (por ejemplo c01)."
  }
}

variable "portal_version" {
  type        = string
  description = "Version funcional del Portal prevista para los ensayos U3 (app_version)."

  validation {
    condition     = can(regex("^[A-Za-z0-9._-]{2,40}$", var.portal_version))
    error_message = "portal_version debe tener entre 2 y 40 caracteres: letras, numeros, punto, guion o guion bajo."
  }
}

variable "build_ref" {
  type        = string
  description = "Referencia real del artefacto desplegado (por ejemplo base-1 o et-1)."

  validation {
    condition     = can(regex("^[A-Za-z0-9._-]{4,80}$", var.build_ref))
    error_message = "build_ref debe tener entre 4 y 80 caracteres: letras, numeros, punto, guion o guion bajo."
  }
}

variable "ami_ssm_parameter" {
  type        = string
  description = "Parametro publico de Canonical con la AMI vigente de Ubuntu Server 24.04 LTS x86_64."
  default     = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

variable "instance_type" {
  type        = string
  description = "Tipo de instancia EC2 (2 vCPU requeridas por el limite de CPU del servicio del Portal)."
  default     = "m7i-flex.large"
}

variable "instance_profile_name" {
  type        = string
  description = "Perfil de instancia autorizado por Learner Lab."
  default     = "LabInstanceProfile"
}

variable "availability_zones" {
  type        = list(string)
  description = "Dos zonas de disponibilidad distintas para las subredes A y B."
  default     = ["us-east-1a", "us-east-1b"]

  validation {
    condition     = length(var.availability_zones) == 2 && length(distinct(var.availability_zones)) == 2
    error_message = "Se requieren exactamente dos zonas de disponibilidad distintas."
  }
}

variable "asg_min_size" {
  type        = number
  description = "Capacidad minima del ASG. 0 en la etapa de apoyos (sin instancias); 2 en la etapa completa."
  default     = 2
}

variable "asg_initial_desired" {
  type        = number
  description = "Capacidad deseada inicial al crear el ASG. Despues la administra el controlador de escalamiento."
  default     = 2
}

variable "max_capacity" {
  type        = number
  description = "Capacidad maxima del ASG."
  default     = 3

  validation {
    condition     = var.max_capacity >= 2 && var.max_capacity + var.replacement_reserve <= 6
    error_message = "max_capacity debe ser al menos 2 y, sumada a replacement_reserve, no superar 6 EC2."
  }
}

variable "replacement_reserve" {
  type        = number
  description = "Posiciones reservadas para reemplazos y rebalanceos (1 a 3, segun el README del Portal)."
  default     = 2

  validation {
    condition     = var.replacement_reserve >= 1 && var.replacement_reserve <= 3
    error_message = "replacement_reserve debe estar entre 1 y 3."
  }
}

variable "target_cpu_percent" {
  type        = number
  description = "Objetivo de CPU promedio del grupo para la politica de target tracking."
  default     = 25
}

variable "instance_warmup_seconds" {
  type        = number
  description = "Calentamiento de instancia nueva para la politica de escalamiento."
  default     = 180
}

variable "health_check_grace_seconds" {
  type        = number
  description = "Gracia de salud desde InService para que termine el bootstrap."
  default     = 300
}

variable "detailed_monitoring" {
  type        = bool
  description = "Monitoreo detallado de EC2 (1 minuto), necesario para que target tracking vea la carga."
  default     = true
}

variable "max_load_seconds" {
  type        = number
  description = "Techo de duracion de una activacion de carga del Portal (5 a 600 s)."
  default     = 600
}

variable "max_cpu_percent" {
  type        = number
  description = "Techo de intensidad nominal por proceso del Portal (10 a 90)."
  default     = 90
}

variable "max_workers" {
  type        = number
  description = "Procesos de carga maximos del Portal (1 o 2)."
  default     = 2
}

variable "allowed_cidr" {
  type        = string
  description = "Origen autorizado para HTTP hacia el ALB (la IP del operador en /32)."
  default     = "0.0.0.0/0"

  validation {
    condition     = can(cidrhost(var.allowed_cidr, 0))
    error_message = "allowed_cidr debe ser un CIDR valido (por ejemplo 203.0.113.10/32)."
  }
}
