terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Bootstrap uses LOCAL state on purpose: it creates the bucket that every
  # other stack stores its state in. See docs/adr/0002-bootstrap-local-state.md
}
