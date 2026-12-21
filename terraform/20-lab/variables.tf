variable "region" {
  description = "AWS region."
  type        = string
  default     = "eu-central-1"
}

variable "project" {
  description = "Project name, used in names and the Project tag."
  type        = string
  default     = "aws-multiaz-linux-web-platform"
}

variable "owner" {
  description = "Value of the Owner tag."
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR block."
  type        = string
  default     = "10.10.0.0/16"
}

variable "azs" {
  description = "Availability zones to use (two for Project 1)."
  type        = list(string)
  default     = ["eu-central-1a", "eu-central-1b"]
}

variable "single_nat_gateway" {
  description = "true: one NAT gateway for the whole lab (cheaper, single point of failure). false: one per AZ."
  type        = bool
  default     = true
}

variable "enable_test_instance" {
  description = "Create one small private instance to prove SSM access through the NAT."
  type        = bool
  default     = true
}

variable "expires_at" {
  description = "Planned teardown time (UTC). Set by `make up`; read by the cost reaper later."
  type        = string
  default     = "not-set"
}
