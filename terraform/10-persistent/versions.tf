terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Partial backend: bucket, key and region are passed by `make persistent-init`
  # (read from the bootstrap stack output), so no account ID is stored in Git.
  backend "s3" {}
}
