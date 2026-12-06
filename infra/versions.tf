terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # bucket と region は terraform init -backend-config=... で渡す (bootstrap の出力)
  backend "s3" {
    key          = "infra/terraform.tfstate"
    use_lockfile = true # DynamoDB なしで state をロックする (Terraform 1.10 以降)
    encrypt      = true
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
    }
  }
}
