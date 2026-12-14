########################################
# Restaurant tiles: tiles/<release>/<gh5>.json + tiles/latest.json, written
# monthly by the backend repo's build-tiles workflow, read lazily by
# restaurants-nearby. Private; only those two roles touch it.
########################################

resource "aws_s3_bucket" "tiles" {
  # Account id suffix keeps the global bucket name unique.
  bucket = "${var.app_name}-tiles-${local.web_app_account_id}"
  tags   = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-tiles" }))
}

resource "aws_s3_bucket_public_access_block" "tiles" {
  bucket                  = aws_s3_bucket.tiles.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "tiles" {
  bucket = aws_s3_bucket.tiles.id
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "tiles" {
  bucket = aws_s3_bucket.tiles.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_ssm_parameter" "tiles_bucket" {
  name        = "/${var.app_name}/tiles/TILES_BUCKET"
  description = "Restaurant tiles bucket, read by the backend build-tiles workflow"
  type        = "String"
  value       = aws_s3_bucket.tiles.id
  tags        = merge(local.standard_tags, tomap({ "name" = "${var.app_name}-tiles-bucket" }))
}

output "tiles_bucket" {
  description = "Restaurant tiles bucket name"
  value       = aws_s3_bucket.tiles.id
}
