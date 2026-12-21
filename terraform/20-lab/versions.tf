terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Partial backend: bucket, key and region are passed by `make up` / `make down`.
  backend "s3" {}
}
