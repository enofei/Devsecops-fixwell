# cld/iam/prowler-roles.tf
# Prowler scanner role — OIDC-assumable from GitHub Actions
# Role ARN stored as GitHub repository variable (not a secret — it's infrastructure metadata)
# No secrets stored in GitHub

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

data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

# --- Prowler Scanner Role (OIDC-assumable from GitHub) ---
resource "aws_iam_role" "prowler_scanner" {
  name               = "CLD-Prowler-Scanner"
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

resource "aws_iam_role_policy_attachment" "prowler_scanner_audit" {
  role       = aws_iam_role.prowler_scanner.name
  policy_arn = "arn:aws:iam::aws:policy/SecurityAudit"
}

resource "aws_iam_role_policy_attachment" "prowler_scanner_readonly" {
  role       = aws_iam_role.prowler_scanner.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# --- Outputs ---
output "prowler_scanner_role_arn" {
  value = aws_iam_role.prowler_scanner.arn
}
