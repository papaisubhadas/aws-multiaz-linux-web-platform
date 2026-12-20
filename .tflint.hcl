plugin "aws" {
  enabled = true
  version = "0.38.0" # run `tflint --init`; update to the current release
  source  = "github.com/terraform-linters/tflint-ruleset-aws"
}
