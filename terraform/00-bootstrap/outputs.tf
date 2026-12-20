output "state_bucket" {
  description = "Name of the remote state bucket."
  value       = aws_s3_bucket.state.id
}

output "github_plan_role_arn" {
  description = "Role for GitHub Actions (read-only terraform plan)."
  value       = aws_iam_role.github_plan.arn
}

output "backend_snippet" {
  description = "Paste into the backend block of the next stacks (change the key per stack)."
  value       = <<-EOT
    terraform {
      backend "s3" {
        bucket       = "${aws_s3_bucket.state.id}"
        key          = "10-persistent/terraform.tfstate"
        region       = "${var.region}"
        encrypt      = true
        use_lockfile = true
      }
    }
  EOT
}
