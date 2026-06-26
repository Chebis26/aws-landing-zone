terraform {
  required_version = ">= 1.7"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "your-terraform-state-bucket"
    key            = "landing-zone/prod/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-state-lock"
  }
}

provider "aws" {
  region = var.primary_region
  alias  = "management"

  default_tags {
    tags = {
      ManagedBy   = "Terraform"
      Environment = "Production"
      Project     = "LandingZone"
    }
  }
}

provider "aws" {
  region = var.primary_region
  alias  = "log_archive"

  assume_role {
    role_arn = "arn:aws:iam::${module.organizations.log_archive_account_id}:role/TerraformExecutionRole"
  }
}

provider "aws" {
  region = var.dr_region
  alias  = "log_archive_dr"

  assume_role {
    role_arn = "arn:aws:iam::${module.organizations.log_archive_account_id}:role/TerraformExecutionRole"
  }
}

module "organizations" {
  source = "../../modules/organizations"

  log_archive_email      = var.log_archive_email
  security_tooling_email = var.security_tooling_email
  shared_services_email  = var.shared_services_email
}

module "scp" {
  source = "../../modules/scp"

  root_id         = module.organizations.root_id
  workloads_ou_id = module.organizations.workloads_prod_ou_id
  allowed_regions = var.allowed_regions
}

module "logging" {
  source = "../../modules/logging"

  prefix                 = var.prefix
  log_archive_account_id = module.organizations.log_archive_account_id
  management_account_id  = data.aws_caller_identity.current.account_id

  providers = {
    aws.log_archive    = aws.log_archive
    aws.log_archive_dr = aws.log_archive_dr
  }
}

module "iam" {
  source = "../../modules/iam"

  security_tooling_account_id = module.organizations.security_tooling_account_id
  security_audit_external_id  = var.security_audit_external_id
  security_alerts_email       = var.security_alerts_email
  kms_key_id                  = module.logging.kms_key_id
  cloudtrail_log_group_name   = module.logging.cloudtrail_log_group_name
}

data "aws_caller_identity" "current" {}
