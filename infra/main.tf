data "aws_availability_zones" "available" {
  state = "available"
}

# GitHub Actions のデプロイ用ロール (bootstrap で作成済み)
data "aws_iam_role" "deploy" {
  name = "${var.project}-gha-deploy"
}

locals {
  name     = var.project
  vpc_cidr = "10.0.0.0/16"
  azs      = slice(data.aws_availability_zones.available.names, 0, 2)
}

# ---------------------------------------------------------------------------
# VPC: 2つの AZ に public / private サブネット。ノードは private に置く
# ---------------------------------------------------------------------------
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 6.0"

  name = local.name
  cidr = local.vpc_cidr
  azs  = local.azs

  private_subnets = [for i, az in local.azs : cidrsubnet(local.vpc_cidr, 4, i)]      # 10.0.0.0/20, 10.0.16.0/20
  public_subnets  = [for i, az in local.azs : cidrsubnet(local.vpc_cidr, 8, i + 48)] # 10.0.48.0/24, 10.0.49.0/24

  enable_nat_gateway = true
  single_nat_gateway = true # 費用を抑えるため NAT は1つだけ

  # Service type: LoadBalancer がロードバランサーを置くサブネットの目印
  public_subnet_tags  = { "kubernetes.io/role/elb" = 1 }
  private_subnet_tags = { "kubernetes.io/role/internal-elb" = 1 }
}

# ---------------------------------------------------------------------------
# EKS クラスタとマネージドノードグループ
# ---------------------------------------------------------------------------
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  name               = local.name
  kubernetes_version = var.kubernetes_version

  endpoint_public_access = true

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # クラスタを作った主体 (= GitHub Actions の apply ロール) を管理者にする
  enable_cluster_creator_admin_permissions = true

  addons = {
    coredns    = {}
    kube-proxy = {}
    vpc-cni    = { before_compute = true }
  }

  eks_managed_node_groups = {
    default = {
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = var.node_instance_types
      min_size       = 1
      max_size       = 3
      desired_size   = var.node_desired_size
    }
  }

  # アクセスエントリ: aws-auth ConfigMap を使わずに IAM と Kubernetes の権限を結びつける
  access_entries = merge(
    {
      # デプロイ用ロールは default 名前空間の編集だけ (最小権限)
      gha-deploy = {
        principal_arn = data.aws_iam_role.deploy.arn
        policy_associations = {
          edit = {
            policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"
            access_scope = {
              type       = "namespace"
              namespaces = ["default"]
            }
          }
        }
      }
    },
    {
      for i, arn in var.admin_principal_arns : "admin-${i}" => {
        principal_arn = arn
        policy_associations = {
          admin = {
            policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
            access_scope = { type = "cluster" }
          }
        }
      }
    },
  )
}

# ---------------------------------------------------------------------------
# ECR: アプリのコンテナイメージ置き場
# ---------------------------------------------------------------------------
resource "aws_ecr_repository" "app" {
  name                 = "${var.project}-app"
  image_tag_mutability = "IMMUTABLE"
  force_delete         = true # 後片付けで destroy できるように

  image_scanning_configuration {
    scan_on_push = true
  }
}

resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name
  policy = jsonencode({
    rules = [{
      rulePriority = 1
      description  = "直近10個のイメージだけ残す"
      selection    = { tagStatus = "any", countType = "imageCountMoreThan", countNumber = 10 }
      action       = { type = "expire" }
    }]
  })
}
