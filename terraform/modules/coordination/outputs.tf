output "bucket_name" {
  description = "Nombre del bucket de coordinacion."
  value       = aws_s3_bucket.coord.bucket
}
