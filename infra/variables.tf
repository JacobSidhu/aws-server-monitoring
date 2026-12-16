// Inputs for the project. Real values go in terraform.tfvars, which isn't
// committed. Copy terraform.tfvars.example to get started.

// London by default, where the original server was built.
variable "region" {
  type        = string
  description = "Account region"
  default     = "eu-west-2"
}

// Marked sensitive so it doesn't show up in plan output or CI logs.
variable "account_id" {
  type        = string
  description = "Account Id of the account used to provision the resources into"
  sensitive   = true
}

// The IAM user allowed to assume the terraform runner role.
variable "trusted_username" {
  type        = string
  description = "Username of the trusted user to assume role"
  sensitive   = true
}

variable "alert_email" {
  type        = string
  description = "Email address that receives alarm notifications"
}
