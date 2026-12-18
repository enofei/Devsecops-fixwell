# cld/iam/prowler-roles.tf
# Bootstrap IAM role (OIDC-assumable) + Prowler scanner role
# Secrets Manager stores the scanner role ARN — nothing secret stored in GitHub
# Bootstrap role retrieves scanner role ARN from Secrets Manager at runtime

terraform {
  required_version = ">= 1.9.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

# --- OIDC Provider (from DSO-02 trust policy) ---
data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

# --- Secrets Manager: Store CLD_PROWLER_ROLE_ARN ---
resource "aws_secretsmanager_secret" "prowler_role_arn" {
  name         = "sentinel/cld-01/prowler-role-arn"
  description  = "CLD-01 Prowler scanner role ARN (retrieved at runtime, never stored in GitHub)"
  recovery_window_in_days = 7

  tags = {
    Project     = "SENTINEL"
    Track       = "CLD"
    Ticket      = "CLD-01"
    Owner       = "Builder"
    Environment = "prod"
    ManagedBy   = "terraform"
  }
}

resource "aws_secretsmanager_secret_version" "prowler_role_arn" {
  secret_id     = aws_secretsmanager_secret.prowler_role_arn.id
  secret_string = "arn:${data.aws_partition.current.partition}:iam::${data.aws_caller_identity.current.account_id}:role/CLD-Prowler-Scanner"
}

# --- Bootstrap Role (OIDC-assumable, reads Secrets Manager) ---
resource "aws_iam_role" "bootstrap" {
  name               = "CLD-Prowler-Bootstrap"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = data.aws_iam_openid_connect_provider.github.arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "${data.aws_iam_openid_connect_provider.github.url}:aud" = "sts.amazonaws.com"
          "${data.aws_iam_openid_connect_provider.github.url}:sub" = "repo:195695112@1482602789:ref:refs/heads/main"
        }
      }
    }]
  })
}

resource "aws_iam_role_policy" "bootstrap" {
  name = "CLD-Prowler-Bootstrap-Policy"
  role = aws_iam_role.bootstrap.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = aws_secretsmanager_secret.prowler_role_arn.arn
    }]
  })
}

# --- Prowler Scanner Role (assumed after bootstrap retrieves its ARN) ---
resource "aws_iam_role" "prowler_scanner" {
  name               = "CLD-Prowler-Scanner"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        AWS = aws_iam_role.bootstrap.arn
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "prowler_scanner_audit" {
  role       = aws_iam_role.prowler_scanner.name
  policy_arn = "arn:aws:iam::aws:policy/SecurityAudit"
}

resource "aws_iam_role_policy_attachment" "prowler_scanner_readonly" {
  role       = aws_iam_role.prowler_scanner.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# --- Outputs ---
output "bootstrap_role_arn" {
  value = aws_iam_role.bootstrap.arn
}

output "prowler_scanner_role_arn" {
  value = aws_iam_role.prowler_scanner.arn
}

output "secrets_manager_secret_arn" {
  value = aws_secretsmanager_secret.prowler_role_arn.arn
}
