variable "project" {
  description = "リソース名の接頭辞。EKS クラスタ名にもなる。bootstrap 側と同じ値にすること"
  type        = string
  default     = "k8s-course"
}

variable "region" {
  type    = string
  default = "ap-northeast-1"
}

variable "kubernetes_version" {
  description = "EKS の Kubernetes バージョン。撮影前に EKS が標準サポートしているバージョンか確認すること"
  type        = string
  default     = "1.35"
}

variable "node_instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}

variable "node_desired_size" {
  type    = number
  default = 2
}

variable "admin_principal_arns" {
  description = "手元の kubectl から管理者として操作する IAM ユーザー / ロールの ARN"
  type        = list(string)
  default     = []
}
