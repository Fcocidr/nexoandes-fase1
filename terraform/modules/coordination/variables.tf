variable "bucket_name" {
  type        = string
  description = "Nombre del bucket privado de coordinacion de ensayos."
}

variable "tags" {
  type        = map(string)
  description = "Etiquetas comunes que se aplican a los recursos."
}
