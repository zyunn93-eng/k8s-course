# コピーして terraform.tfvars にし、自分の値に書き換える (terraform.tfvars は git に入れない)
github_owner = "your-github-name"
github_repo  = "k8s-course"

# 予算アラート (月 30 USD)。メールアドレスを書くと有効になる
budget_email       = "you@example.com"
monthly_budget_usd = 30
