terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # This lab uses local state on purpose so it can run from a laptop with no
  # extra setup. A real project would use a remote backend (S3 + DynamoDB lock).
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.tags
  }
}
