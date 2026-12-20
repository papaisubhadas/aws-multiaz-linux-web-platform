output "backup_bucket" {
  description = "Backup bucket name (Object Lock, KMS)."
  value       = aws_s3_bucket.backups.id
}

output "backup_kms_key_arn" {
  description = "KMS key used for backup encryption."
  value       = aws_kms_key.backups.arn
}

output "zone_id" {
  description = "Route 53 hosted zone ID."
  value       = aws_route53_zone.main.zone_id
}

output "name_servers" {
  description = "Set these four name servers at your domain registrar."
  value       = aws_route53_zone.main.name_servers
}

output "certificate_arn" {
  description = "Validated ACM certificate ARN (empty until phase 2)."
  value       = one(aws_acm_certificate_validation.main[*].certificate_arn)
}
