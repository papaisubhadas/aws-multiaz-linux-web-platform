variable "region" {
  description = "Primary AWS region."
  type        = string
  default     = "eu-central-1"
}

variable "project" {
  description = "Project name, used in resource names and the Project tag."
  type        = string
  default     = "aws-multiaz-linux-web-platform"
}

variable "owner" {
  description = "Value of the Owner tag (your name or handle)."
  type        = string
}

variable "github_repository" {
  description = "GitHub repository allowed to assume the read-only plan role, as ORG/REPO."
  type        = string
}

variable "create_github_oidc_provider" {
  description = "Create the GitHub OIDC provider. Set false if your account already has one (only one is allowed per account)."
  type        = bool
  default     = true
}

variable "budget_email" {
  description = "Email address that receives AWS Budget alerts."
  type        = string
}

variable "monthly_budget_usd" {
  description = "Monthly budget in USD. Budgets alert; they do not stop spending."
  type        = number
  default     = 50
}
