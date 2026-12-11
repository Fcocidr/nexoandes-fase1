# El bucket se prepara fuera de Terraform por el flujo autorizado del README del Portal.
# Una politica de control de servicio del laboratorio niega s3:GetBucketObjectLockConfiguration,
# lectura que el recurso aws_s3_bucket realiza en cada refresco, por eso solo se referencia.
data "aws_s3_bucket" "coord" {
  bucket = var.bucket_name
}