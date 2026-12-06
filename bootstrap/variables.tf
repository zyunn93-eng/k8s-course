variable "project" {
  description = "リソース名の接頭辞。infra 側の project と同じ値にすること"
  type        = string
  default     = "k8s-course"
}

variable "region" {
  type    = string
  default = "ap-northeast-1"
}

variable "github_owner" {
  description = "GitHub のユーザー名または組織名"
  type        = string
}

variable "github_repo" {
  description = "GitHub のリポジトリ名"
  type        = string
}

variable "github_environment" {
  description = "apply / destroy を承認制にする GitHub Environment の名前"
  type        = string
  default     = "production"
}

variable "budget_email" {
  description = "予算アラートの送信先。null なら予算アラートを作らない"
  type        = string
  default     = null
}

variable "monthly_budget_usd" {
  description = "月の予算 (USD)。実績が 50% / 80% / 100% を超えたとき、予測が 100% を超えそうなときにメールが届く"
  type        = number
  default     = 30
}

variable "existing_oidc_provider_arn" {
  description = "アカウントに GitHub の OIDC プロバイダが既にある場合、その ARN (1アカウントに1つしか作れないため)"
  type        = string
  default     = null
}
