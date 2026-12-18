# cld/cloudtrail/root-activity.tf
# CloudTrail data events for root account activity
# Hardened: S3 Object Lock, KMS with key policy, CloudWatch metric filter + alarm, SNS
# 2026 best practice: Object Lock COMPLIANCE mode, insight selectors, data events on root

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
data "aws_partition" "current" {}

# --- KMS Key for CloudTrail (S3 + CloudWatch) ---
resource "aws_kms_key" "cloudtrail" {
  description             = "KMS key for CloudTrail logs (S3 + CloudWatch)"
  deletion_window_in_days = 30
  enable_key_rotation     = true
  key_usage               = "ENCRYPT_DECRYPT"
  customer_master_key_spec = "SYMMETRIC_DEFAULT"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowRootAccountRequiredActions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action = [
          "kms:DescribeKey",
          "kms:GetKeyPolicy",
          "kms:PutKeyPolicy",
          "kms:CreateGrant",
          "kms:ListGrants",
          "kms:RevokeGrant"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ViaService" = "kms.${data.aws_partition.current.region}.amazonaws.com"
          }
        }
      },
      {
        Sid    = "AllowCloudTrailService"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.${data.aws_partition.current.partition}.amazonaws.com"
        }
        Action = [
          "kms:GenerateDataKey*",
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:EncryptionContext:aws:cloudtrail:arn" = "arn:${data.aws_partition.current.partition}:cloudtrail:${data.aws_partition.current.region}:${data.aws_caller_identity.current.account_id}:trail/root-activity-trail"
          }
        }
      },
      {
        Sid    = "AllowCloudWatchLogs"
        Effect = "Allow"
        Principal = {
          Service = "logs.${data.aws_partition.current.partition}.amazonaws.com"
        }
        Action = [
          "kms:Encrypt*",
          "kms:Decrypt*",
          "kms:ReEncrypt*",
          "kms:GenerateDataKey*",
          "kms:DescribeKey"
        ]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:EncryptionContext:aws:logs:arn" = "arn:${data.aws_partition.current.partition}:logs:${data.aws_partition.current.region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/cloudtrail/root-activity:*"
          }
        }
      }
    ]
  })
}

resource "aws_kms_alias" "cloudtrail" {
  name          = "alias/sentinel/cloudtrail/root-activity"
  target_key_id = aws_kms_key.cloudtrail.key_id
}

# --- S3 Bucket for CloudTrail Logs (Object Lock for Compliance) ---
resource "aws_s3_bucket" "cloudtrail_logs" {
  bucket = "sentinel-cloudtrail-logs-${data.aws_caller_identity.current.account_id}"

  object_lock_enabled = true
  object_lock_configuration {
    object_lock_enabled = "Enabled"
    rule {
      default_retention {
        mode = "COMPLIANCE"
        days = 2555  # 7 years
      }
    }
  }

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        kms_master_key_id = aws_kms_key.cloudtrail.arn
        sse_algorithm     = "aws:kms"
      }
      bucket_key_enabled = true
    }
  }

  versioning {
    enabled = true
  }

  lifecycle_rule {
    enabled = true
    noncurrent_version_expiration {
      noncurrent_days = 365
    }
  }
}

resource "aws_s3_bucket_public_access_block" "cloudtrail_logs" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_policy" "cloudtrail_logs" {
  bucket = aws_s3_bucket.cloudtrail_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.${data.aws_partition.current.partition}.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = "arn:${data.aws_partition.current.partition}:s3:::${aws_s3_bucket.cloudtrail_logs.bucket}"
        Condition = {
          StringEquals = {
            "aws:SourceAccount" = data.aws_caller_identity.current.account_id
          }
        }
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.${data.aws_partition.current.partition}.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "arn:${data.aws_partition.current.partition}:s3:::${aws_s3_bucket.cloudtrail_logs.bucket}/AWSLogs/${data.aws_caller_identity.current.account_id}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl"                    = "bucket-owner-full-control"
            "aws:SourceAccount"               = data.aws_caller_identity.current.account_id
            "aws:SourceArn"                   = "arn:${data.aws_partition.current.partition}:cloudtrail:${data.aws_partition.current.region}:${data.aws_caller_identity.current.account_id}:trail/root-activity-trail"
          }
        }
      }
    ]
  })
}

# --- CloudWatch Log Group ---
resource "aws_cloudwatch_log_group" "root_activity" {
  name              = "/aws/cloudtrail/root-activity"
  retention_in_days = 365
  kms_key_id        = aws_kms_key.cloudtrail.arn
}

# --- IAM Role for CloudTrail → CloudWatch ---
resource "aws_iam_role" "cloudtrail_cloudwatch" {
  name = "CloudTrail_CloudWatchLogs_Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "cloudtrail.${data.aws_partition.current.partition}.amazonaws.com"
      }
      Action = "sts:AssumeRole"
      Condition = {
        StringEquals = {
          "aws:SourceAccount" = data.aws_caller_identity.current.account_id
        }
        ArnLike = {
          "aws:SourceArn" = "arn:${data.aws_partition.current.partition}:cloudtrail:${data.aws_partition.current.region}:${data.aws_caller_identity.current.account_id}:trail/root-activity-trail"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "cloudtrail_cloudwatch" {
  name = "CloudTrail_CloudWatchLogs_Policy"
  role = aws_iam_role.cloudtrail_cloudwatch.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
      Resource = aws_cloudwatch_log_group.root_activity.arn
    }]
  })
}

# --- CloudTrail for Root Activity ---
resource "aws_cloudtrail" "root_activity" {
  name                          = "root-activity-trail"
  is_multi_region_trail         = true
  enable_logging                = true
  include_global_service_events = true
  is_organization_trail         = false
  s3_bucket_name                = aws_s3_bucket.cloudtrail_logs.bucket
  cloud_watch_logs_group_arn    = aws_cloudwatch_log_group.root_activity.arn
  cloud_watch_logs_role_arn     = aws_iam_role.cloudtrail_cloudwatch.arn
  kms_key_id                    = aws_kms_key.cloudtrail.arn

  event_selector {
    read_write_type           = "All"
    include_management_events = true
    data_resource {
      type   = "AWS::IAM::User"
      values = ["arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:user/root"]
    }
  }

  # 2026 best practice: Insight selectors for anomalous API call rate detection
  insight_selector {
    insight_type = "ApiCallRateInsight"
  }

  insight_selector {
    insight_type = "ApiErrorRateInsight"
  }

  tags = {
    Name = "root-activity-trail"
  }
}

# --- Metric Filter: Root Activity ---
resource "aws_cloudwatch_metric_filter" "root_activity" {
  name           = "root-activity-metric"
  log_group_name = aws_cloudwatch_log_group.root_activity.name
  pattern        = "{ $.userIdentity.type = \"Root\" }"

  metric_transformation {
    name      = "RootActivityCount"
    namespace = "Security/RootActivity"
    value     = "1"
  }
}

# --- Alarm: Any Root Activity ---
resource "aws_cloudwatch_metric_alarm" "root_activity" {
  alarm_name          = "root-activity-alarm"
  alarm_description   = "Alert on ANY root account API activity"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "RootActivityCount"
  namespace           = "Security/RootActivity"
  period              = 60
  statistic           = "Sum"
  threshold           = 0
  treat_missing_data  = "notBreaching"
  alarm_actions       = [aws_sns_topic.security_alerts.arn]
  ok_actions          = [aws_sns_topic.security_alerts.arn]
  insufficient_data_actions = []
}

# --- SNS Topic for Security Alerts ---
resource "aws_sns_topic" "security_alerts" {
  name = "sentinel-security-alerts"

  server_side_encryption = {
    kms_master_key_id = aws_kms_key.cloudtrail.arn
  }
}

resource "aws_sns_topic_policy" "security_alerts" {
  arn    = aws_sns_topic.security_alerts.arn
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "AllowCloudWatchAlarms"
      Effect = "Allow"
      Principal = {
        Service = "cloudwatch.amazonaws.com"
      }
      Action   = "SNS:Publish"
      Resource = aws_sns_topic.security_alerts.arn
    }]
  })
}

resource "aws_sns_topic_subscription" "security_email" {
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "email"
  endpoint  = var.security_email  # Use variable
}

resource "aws_sns_topic_subscription" "security_chat" {
  topic_arn = aws_sns_topic.security_alerts.arn
  protocol  = "https"
  endpoint  = var.security_webhook_url  # Slack/Teams webhook
}

# --- Variables ---
variable "security_email" {
  description = "Email for security alerts"
  type        = string
  validation {
    condition     = can(regex("^[^@]+@[^@]+\\.[^@]+$", var.security_email))
    error_message = "Must be a valid email address."
  }
}

variable "security_webhook_url" {
  description = "Slack/Teams webhook URL for security alerts"
  type        = string
  default     = ""
}
