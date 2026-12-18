# cld/config/root-compliance.tf
# AWS Config Rules for continuous root account compliance
# Runs continuously, detects drift between Prowler scans
# CIS AWS Foundations v4.0 — Root Account Controls 1.1–1.4 + hardware MFA

terraform {
  required_version = ">= 1.9.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be one of: dev, staging, prod."
  }
}

provider "aws" {
  region = "us-east-1"
  default_tags {
    tags = {
      Project     = "SENTINEL"
      Track       = "CLD"
      Ticket      = "CLD-01"
      Owner       = "Builder"
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

data "aws_caller_identity" "current" {}

# --- AWS Config Configuration Recorder ---
resource "aws_config_configuration_recorder" "main" {
  name     = "sentinel-config-recorder"
  role_arn = aws_iam_role.config.arn

  recording_group {
    all_supported                 = false
    include_global_resource_types = true
    resource_types = [
      "AWS::IAM::User",
      "AWS::IAM::VirtualMFADevice",
      "AWS::Account::AlternateContact"
    ]
  }
}

resource "aws_config_delivery_channel" "main" {
  name           = "sentinel-config-delivery"
  s3_bucket_name = aws_s3_bucket.config_logs.bucket
  snapshot_delivery_properties {
    delivery_frequency = "TwentyFour_Hours"
  }
}

resource "aws_s3_bucket" "config_logs" {
  bucket = "sentinel-config-logs-${data.aws_caller_identity.current.account_id}"

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        sse_algorithm = "AES256"
      }
    }
  }

  versioning {
    enabled = true
  }

  lifecycle_rule {
    enabled = true
    expiration {
      days = 365
    }
  }
}

resource "aws_s3_bucket_policy" "config_logs" {
  bucket = aws_s3_bucket.config_logs.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "AWSConfigBucketPermissionsCheck"
      Effect = "Allow"
      Principal = {
        Service = "config.amazonaws.com"
      }
      Action   = "s3:GetBucketAcl"
      Resource = "arn:aws:s3:::${aws_s3_bucket.config_logs.bucket}"
    }, {
      Sid    = "AWSConfigBucketDelivery"
      Effect = "Allow"
      Principal = {
        Service = "config.amazonaws.com"
      }
      Action   = "s3:PutObject"
      Resource = "arn:aws:s3:::${aws_s3_bucket.config_logs.bucket}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"
      Condition = {
        StringEquals = {
          "s3:x-amz-acl" = "bucket-owner-full-control"
        }
      }
    }]
  })
}

resource "aws_iam_role" "config" {
  name = "AWSConfigRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "config.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy" "config" {
  name = "AWSConfigPolicy"
  role = aws_iam_role.config.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "s3:PutObject",
        "s3:PutObjectAcl",
        "s3:GetBucketAcl"
      ]
      Resource = [
        aws_s3_bucket.config_logs.arn,
        "${aws_s3_bucket.config_logs.arn}/*"
      ]
    }]
  })
}

# --- Config Rule: Root MFA Enabled (CIS 1.1) ---
resource "aws_config_config_rule" "root_mfa_enabled" {
  name = "root-account-mfa-enabled"
  description = "Checks if root account has MFA enabled"

  source {
    owner             = "AWS"
    source_identifier = "ROOT_ACCOUNT_MFA_ENABLED"
  }

  scope {
    compliance_resource_types = ["AWS::IAM::User"]
  }
}

# --- Config Rule: No Root Access Keys (CIS 1.2) ---
resource "aws_config_config_rule" "root_access_key_check" {
  name = "root-account-access-key-check"
  description = "Checks if root account has any access keys"

  source {
    owner             = "AWS"
    source_identifier = "ROOT_ACCOUNT_ACCESS_KEY_CHECK"
  }

  scope {
    compliance_resource_types = ["AWS::IAM::User"]
  }
}

# --- Config Rule: MFA for Console Access (CIS 1.1/1.3) ---
resource "aws_config_config_rule" "mfa_console_access" {
  name = "mfa-enabled-for-iam-console-access"
  description = "Checks if MFA is enabled for all IAM users with console access"

  source {
    owner             = "AWS"
    source_identifier = "MFA_ENABLED_FOR_IAM_CONSOLE_ACCESS"
  }
}

# --- Config Rule: Hardware MFA for Root (CIS 1.3) ---
resource "aws_config_config_rule" "root_hardware_mfa" {
  name = "root-account-hardware-mfa-enabled"
  description = "Checks if root account has hardware MFA enabled"

  source {
    owner             = "AWS"
    source_identifier = "ROOT_ACCOUNT_HARDWARE_MFA_ENABLED"
  }

  scope {
    compliance_resource_types = ["AWS::IAM::User"]
  }
}

# --- Config Rule: Alternate Contacts (CIS 1.4) ---
resource "aws_config_config_rule" "alternate_contacts" {
  name = "account-alternate-contacts-configured"
  description = "Checks if alternate contacts are configured"

  source {
    owner             = "AWS"
    source_identifier = "ACCOUNT_ALTERNATE_CONTACTS_CONFIGURED"
  }
}

# --- Config Aggregator (for multi-account future) ---
resource "aws_config_configuration_aggregator" "main" {
  name = "sentinel-config-aggregator"

  account_aggregation_sources {
    account_ids = [data.aws_caller_identity.current.account_id]
    all_aws_regions = false
    regions = ["us-east-1"]
  }
}

# --- Output compliance status for CI ---
output "config_rules" {
  description = "Config rule names for CI verification"
  value = [
    aws_config_config_rule.root_mfa_enabled.name,
    aws_config_config_rule.root_access_key_check.name,
    aws_config_config_rule.mfa_console_access.name,
    aws_config_config_rule.root_hardware_mfa.name,
    aws_config_config_rule.alternate_contacts.name,
  ]
}
