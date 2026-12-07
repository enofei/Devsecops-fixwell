resource "aws_iam_role" "github_actions_role" {
  name               = "GitHubActions-DevsecopsFixwell"
  assume_role_policy = file("${path.module}/aws/trust-policy.json")
}