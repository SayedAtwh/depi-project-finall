terraform {
  # 1.9+ is needed for variable validations that reference other variables.
  required_version = ">= 1.9.0, < 2.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.0, < 7.0"
    }
  }

  # ------------------------------------------------------------------
  # State backend
  # Default: LOCAL state (terraform.tfstate in this folder, git-ignored).
  # For team use, switch to S3 after the bucket exists (do not let this
  # project create its own state bucket). Terraform >= 1.10 supports
  # native S3 locking with use_lockfile (no DynamoDB table needed).
  # ------------------------------------------------------------------
  # backend "s3" {
  #   bucket       = "CHANGE-ME-terraform-platform-state"
  #   key          = "terraform-platform/dev/terraform.tfstate"
  #   region       = "eu-west-3"
  #   encrypt      = true
  #   use_lockfile = true
  # }
}
