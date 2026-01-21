# backend (REMOTE STATE)
terraform {
  backend "s3" {
    bucket  = "amzn-s3-backendtf"
    region  = "us-east-1"
    key     = "s3-backend/terraform.tfstate"
    encrypt = true
  }

  required_version = ">= 1.14.3"
  required_providers {
    aws = {
      version = "> 4.0"
      source  = "hashicorp/aws"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}