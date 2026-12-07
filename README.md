# GitHub Actions × OIDC × Terraform で作る Amazon EKS

アクセスキーを一切使わずに、GitHub Actions から AWS 上に Kubernetes (EKS) 環境を構築し、アプリをデプロイするまでの教材リポジトリです。

## 解説動画 (YouTube)

再生リスト: [GitHub Actions × OIDC × Terraform で EKS を作る](https://www.youtube.com/playlist?list=PLDiMXN1Vy_2o)

| 回 | 内容 |
|---|---|
| 第1回 | [アクセスキーなしで AWS に入る (OIDC) と、イミュータブル subject の落とし穴](https://www.youtube.com/watch?v=0mBs_CP4MGA) |
| 第2回 | [Terraform の state を S3 で安全に管理する (use_lockfile)](https://youtu.be/ZJ3LTbjbMC4) |
| 第3回 | [PR で plan、マージで apply (承認付き Environment)](https://youtu.be/KWJ1uXx0OC8) |
| 第4回 | [EKS のための VPC 設計 (サブネットの大きさ・NAT・タグ)](https://youtu.be/GDj2VDOwdXA) |
| 第5回 | [Terraform で EKS クラスタを作る (承認して apply、kubectl get nodes まで)](https://youtu.be/MZSdqX4lGc0) |
| 第6回 | [アプリを ECR に push して EKS にデプロイ (止まらずに切り替わる)](https://youtu.be/9n5zK0KXHvE) |
| 第7回 | [EKS の後片付けと費用管理 (最終回)](https://youtu.be/_ixwZYAiRVQ) |

```
GitHub (PR) ──plan──▶  読み取り専用ロール ─┐
GitHub (main) ─apply─▶ 管理ロール (承認制) ─┼─ OIDC ─▶ AWS: VPC / EKS / ECR
GitHub (main) ─deploy▶ デプロイロール ─────┘              └─ demo-app (LoadBalancer)
```

## 費用についての注意

置いておくだけで課金されます (東京リージョンの目安。最新の料金は AWS で確認してください)。

| リソース | 目安 |
|---|---|
| EKS コントロールプレーン | 約 0.10 USD/時 |
| NAT ゲートウェイ | 約 0.06 USD/時 + 通信量 |
| t3.medium × 2 | 約 0.11 USD/時 |
| ロードバランサー | 約 0.03 USD/時 |

**合計で 1 時間あたり約 0.3 USD (1 日つけっぱなしで約 7 USD)。使い終わったら必ず `destroy` ワークフローを実行してください。**

## 構成

| フォルダ | 内容 | 実行する場所 |
|---|---|---|
| `bootstrap/` | state 用 S3 バケット、GitHub OIDC プロバイダ、IAM ロール 3 つ | 手元 (最初に 1 回だけ) |
| `infra/` | VPC、EKS、ECR | GitHub Actions |
| `app/`, `k8s/` | デモアプリと Kubernetes マニフェスト | GitHub Actions |
| `.github/workflows/` | plan / apply / deploy / destroy | — |

### 3 つの IAM ロール

| ロール | 引き受けられるジョブ (OIDC の `sub`) | 権限 |
|---|---|---|
| `*-gha-plan` | `repo:OWNER/REPO:pull_request` | ReadOnlyAccess + state のロック |
| `*-gha-apply` | `repo:OWNER/REPO:environment:production` | AdministratorAccess (教材のため。本番では絞る) |
| `*-gha-deploy` | `repo:OWNER/REPO:ref:refs/heads/main` | ECR への push、EKS の `default` 名前空間の編集のみ |

## 手順

### 1. 準備
- AWS アカウントと、管理者権限でコンソールにログインできるユーザー。手元の CLI は `aws login` (コンソールのログインで一時的な認証情報を取得。アクセスキー不要) で認証する
- Terraform 1.10 以降、AWS CLI、GitHub CLI (`gh`)
- このリポジトリを自分の GitHub に作成

### 2. bootstrap (手元で 1 回だけ)
```bash
cd bootstrap
cp example.tfvars terraform.tfvars   # github_owner / github_repo / budget_email を書き換える
terraform init
terraform apply
terraform output -raw gh_variable_commands   # 表示されたコマンドをリポジトリのフォルダで実行
```
> **OIDC の sub の形式を確認してください。** 新しいリポジトリでは、sub が数値 ID 付きの「イミュータブル subject」になっていることがあります。
> ```bash
> gh api repos/OWNER/REPO/actions/oidc/customization/sub
> # "use_immutable_subject": true なら、terraform.tfvars に github_owner_id / github_repo_id を指定する
> gh api users/OWNER --jq .id
> gh api repos/OWNER/REPO --jq .id
> ```
> 指定しないと、Actions で `Not authorized to perform sts:AssumeRoleWithWebIdentity` になります。

> bootstrap の state (`bootstrap/terraform.tfstate`) は手元にだけ残ります。消さないでください。
> アカウントに GitHub の OIDC プロバイダが既にある場合は `existing_oidc_provider_arn` を指定します。

手元の kubectl からクラスタを操作したい場合は、自分の IAM の ARN を登録します。
```bash
gh variable set EKS_ADMIN_ARNS --body '["arn:aws:iam::123456789012:user/you"]'
```

### 3. GitHub の Environment を作る
リポジトリの Settings → Environments → `production` を作成し、Required reviewers に自分を追加します。apply と destroy はここで承認されるまで止まります。

### 4. インフラを作る
`infra/` を変更する PR を出すと plan が実行されます。main にマージすると、承認後に apply が実行されます (15〜20 分)。

### 5. アプリをデプロイ
Actions → deploy → Run workflow。最後に表示される URL を開くと、応答した Pod の名前が返ります。

### 6. 後片付け
Actions → destroy → `destroy` と入力して実行。ロードバランサーを先に消してから `terraform destroy` します。
bootstrap も消す場合は、S3 バケットを空にしてから手元で `terraform destroy` してください。
