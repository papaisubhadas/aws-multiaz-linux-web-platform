provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      Owner     = var.owner
      ManagedBy = "terraform"
      Layer     = "persistent"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  backup_bucket = "${var.project}-backups-${data.aws_caller_identity.current.account_id}"
}

# ---------------------------------------------------------------------------
# KMS key for backups
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "kms_backups" {
  #checkov:skip=CKV_AWS_111:KMS key policy. Resource "*" means this key and is required. Account root delegation is the AWS default key policy; real access is limited by IAM. See ADR 0004.
  #checkov:skip=CKV_AWS_356:KMS key policy. Resource "*" means this key and is required. See ADR 0004.
  #checkov:skip=CKV_AWS_109:KMS key policy. Root delegation to IAM is the AWS default and is how IAM-based access to the key works. See ADR 0004.

  statement {
    sid       = "EnableAccountAdministration"
    actions   = ["kms:*"]
    resources = ["*"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
  }
}

resource "aws_kms_key" "backups" {
  description             = "${var.project} backup encryption key"
  enable_key_rotation     = true
  deletion_window_in_days = 7
  policy                  = data.aws_iam_policy_document.kms_backups.json
}

resource "aws_kms_alias" "backups" {
  name          = "alias/${var.project}-backups"
  target_key_id = aws_kms_key.backups.key_id
}

# ---------------------------------------------------------------------------
# Backup bucket: versioned, KMS-encrypted, Object Lock (GOVERNANCE)
# ---------------------------------------------------------------------------
resource "aws_s3_bucket" "backups" {
  #checkov:skip=CKV_AWS_18:Lab bucket. Access logging needs a second log bucket; CloudTrail records management activity. See ADR 0004.
  #checkov:skip=CKV_AWS_144:Single-region lab. A cross-region copy is planned for the DR drill (stretch goal). See ADR 0004.
  #checkov:skip=CKV2_AWS_62:No consumer for bucket events in this lab.

  bucket              = local.backup_bucket
  object_lock_enabled = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_s3_bucket_versioning" "backups" {
  bucket = aws_s3_bucket.backups.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_object_lock_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    default_retention {
      mode = "GOVERNANCE"
      days = var.object_lock_days
    }
  }

  depends_on = [aws_s3_bucket_versioning.backups]
}

resource "aws_s3_bucket_server_side_encryption_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    bucket_key_enabled = true

    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.backups.arn
    }
  }
}

resource "aws_s3_bucket_public_access_block" "backups" {
  bucket                  = aws_s3_bucket.backups.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "backups" {
  bucket = aws_s3_bucket.backups.id

  rule {
    id     = "expire-old-versions"
    status = "Enabled"

    filter {}

    noncurrent_version_expiration {
      noncurrent_days = var.noncurrent_version_days
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }

  rule {
    id     = "clean-delete-markers"
    status = "Enabled"

    filter {}

    expiration {
      expired_object_delete_marker = true
    }
  }

  depends_on = [aws_s3_bucket_versioning.backups]
}

data "aws_iam_policy_document" "backups_bucket" {
  statement {
    sid       = "DenyInsecureTransport"
    effect    = "Deny"
    actions   = ["s3:*"]
    resources = [aws_s3_bucket.backups.arn, "${aws_s3_bucket.backups.arn}/*"]

    principals {
      type        = "*"
      identifiers = ["*"]
    }

    condition {
      test     = "Bool"
      variable = "aws:SecureTransport"
      values   = ["false"]
    }
  }
}

resource "aws_s3_bucket_policy" "backups" {
  bucket = aws_s3_bucket.backups.id
  policy = data.aws_iam_policy_document.backups_bucket.json

  depends_on = [aws_s3_bucket_public_access_block.backups]
}

# ---------------------------------------------------------------------------
# DNS zone (phase 1)
# ---------------------------------------------------------------------------
resource "aws_route53_zone" "main" {
  #checkov:skip=CKV2_AWS_38:DNSSEC is out of scope for the lab. Listed as a production improvement.
  #checkov:skip=CKV2_AWS_39:Query logging adds CloudWatch cost; out of scope for the lab.

  name    = var.domain_name
  comment = "${var.project} lab zone"
}

# ---------------------------------------------------------------------------
# TLS certificate (phase 2: set enable_certificate = true after delegation)
# ---------------------------------------------------------------------------
resource "aws_acm_certificate" "main" {
  count = var.enable_certificate ? 1 : 0

  domain_name               = var.domain_name
  subject_alternative_names = ["*.${var.domain_name}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "cert_validation" {
  for_each = var.enable_certificate ? {
    for dvo in aws_acm_certificate.main[0].domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = aws_route53_zone.main.zone_id
}

resource "aws_acm_certificate_validation" "main" {
  count = var.enable_certificate ? 1 : 0

  certificate_arn         = aws_acm_certificate.main[0].arn
  validation_record_fqdns = [for r in aws_route53_record.cert_validation : r.fqdn]
}
