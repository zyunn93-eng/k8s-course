# コピーして terraform.tfvars にし、自分の値に書き換える (terraform.tfvars は git に入れない)
github_owner = "your-github-name"
github_repo  = "k8s-course"

# OIDC の sub がイミュータブル形式のリポジトリでは ID も指定する (README 参照)
# github_owner_id = 12345678
# github_repo_id  = 987654321

# 予算アラート (月 30 USD)。メールアドレスを書くと有効になる
# budget_email       = "you@example.com"
# monthly_budget_usd = 30
