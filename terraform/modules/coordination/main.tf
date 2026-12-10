# Bucket de apoyo del Portal (bloqueo de ensayo, solicitudes de detencion y eventos). Distinto del backend de Terraform.
resource "aws_s3_bucket" "coord" {
  bucket        = var.bucket_name
  force_destroy = true

  tags = merge(var.tags, { Name = var.bucket_name })
}

resource "aws_s3_bucket_public_access_block" "coord" {
  bucket = aws_s3_bucket.coord.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "coord" {
  bucket = aws_s3_bucket.coord.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
