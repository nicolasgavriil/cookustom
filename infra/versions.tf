terraform {
  required_version = ">= 1.10, < 2.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "account_id" {
  type        = string
  description = "Expected account ID from the AWS console"
  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Enter the 12-digit AWS account ID."
  }
}

provider "aws" {
  region              = "eu-west-1"
  allowed_account_ids = [var.account_id]
  assume_role {
    role_arn     = "arn:aws:iam::${var.account_id}:role/CookustomDeploy"
    session_name = "cookustom-terraform"
  }
  default_tags {
    tags = { Project = "Cookustom" }
  }
}
