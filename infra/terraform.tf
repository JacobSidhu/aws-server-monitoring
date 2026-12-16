// Terraform and provider settings for the whole project.

terraform {

  required_version = ">= 1.10.0, < 2.0.0"
  // Providers used in the project
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~>6.23"
    }
  }

  // State is kept in S3. The bucket, key and region aren't written here,
  // they come from backend.hcl: terraform init -backend-config=backend.hcl
  backend "s3" {}
}

// Everything is created in one region, using the terraform-runner profile.
// allowed_account_ids stops Terraform if that profile points at the wrong
// account, so nothing gets created somewhere it shouldn't.
provider "aws" {
  region              = local.aws.region
  profile             = local.aws.profile
  allowed_account_ids = [local.aws.account_id]
}
