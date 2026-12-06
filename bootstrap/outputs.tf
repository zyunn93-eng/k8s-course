output "state_bucket" {
  value = aws_s3_bucket.tfstate.bucket
}

output "role_arns" {
  value = { for k, r in aws_iam_role.gha : k => r.arn }
}

# GitHub リポジトリの Variables に登録する値 (gh コマンドでそのまま実行できる形)
output "gh_variable_commands" {
  value = join("\n", [
    "gh variable set AWS_REGION --body '${var.region}'",
    "gh variable set TF_STATE_BUCKET --body '${aws_s3_bucket.tfstate.bucket}'",
    "gh variable set TF_PLAN_ROLE_ARN --body '${aws_iam_role.gha["plan"].arn}'",
    "gh variable set TF_APPLY_ROLE_ARN --body '${aws_iam_role.gha["apply"].arn}'",
    "gh variable set DEPLOY_ROLE_ARN --body '${aws_iam_role.gha["deploy"].arn}'",
    "gh variable set EKS_CLUSTER_NAME --body '${var.project}'",
    "gh variable set ECR_REPOSITORY --body '${var.project}-app'",
  ])
}
