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
  description = "Value of the Owner tag."
  type        = string
}

variable "domain_name" {
  description = "Your registered domain, for example example.com."
  type        = string
}

variable "enable_certificate" {
  description = "Phase 2 switch. Keep false until the registrar points the domain at the Route 53 name servers, then set true to request and validate the ACM certificate."
  type        = bool
  default     = false
}

variable "object_lock_days" {
  description = "Default Object Lock retention (GOVERNANCE mode) for backup objects."
  type        = number
  default     = 7
}

variable "noncurrent_version_days" {
  description = "Days before old object versions in the backup bucket are removed (must be at least object_lock_days)."
  type        = number
  default     = 30
}
