provider "aws" {
  # Always Paris. var.aws_region is validated to be eu-west-3.
  region = var.aws_region

  # Optional named profile from ~/.aws/config. No credentials in code.
  profile = var.aws_profile

  # Safety net: Terraform refuses to run against any other account.
  allowed_account_ids = length(var.allowed_account_ids) > 0 ? var.allowed_account_ids : null

  default_tags {
    tags = local.common_tags
  }
}
