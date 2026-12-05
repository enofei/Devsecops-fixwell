resource "aws_iam_policy" "github_actions_permissions" {
  name        = "GitHubActionsPermissions"
  description = "Least privilege policy for GitHub Actions OIDC access"
  policy      = file("${path.module}/aws/permissions-policy.json")
}