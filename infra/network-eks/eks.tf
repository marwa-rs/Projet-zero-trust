data "aws_caller_identity" "current" {}

locals {
  compte = data.aws_caller_identity.current.account_id

  # Identités autorisées à administrer le cluster
  admins_cluster = {
    imane    = "arn:aws:iam::${local.compte}:user/pfs-imane"
    pipeline = "arn:aws:iam::${local.compte}:role/pfs-github-terraform-apply"
    maroua   = "arn:aws:iam::${local.compte}:user/maroua"
    marwa    = "arn:aws:iam::${local.compte}:user/pfs-marwa"
  }
}
module "eks" {
  #checkov:skip=CKV_TF_1:Module du registre officiel Terraform avec une version figée
  source  = "terraform-aws-modules/eks/aws"
  version = "21.30.2"

  name               = "${var.prefix}-eks"
  kubernetes_version = var.kubernetes_version

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  endpoint_public_access                   = true
  enable_cluster_creator_admin_permissions = false


  access_entries = {
    for nom, arn in local.admins_cluster : nom => {
      principal_arn = arn
      policy_associations = {
        admin = {
          policy_arn   = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = { type = "cluster" }
        }
      }
    }
  }
  iam_role_name            = "${var.prefix}-eks-cluster"
  iam_role_use_name_prefix = false

  # Chiffrement par défaut d'AWS, pas de clé KMS dédiée (coût)
  create_kms_key    = false
  encryption_config = null

  # Pas de logs du plan de contrôle (coût), la détection est faite par Falco
  enabled_log_types           = []
  create_cloudwatch_log_group = false

  enable_irsa = false
  # Le plan de contrôle doit joindre l'API de Calico sur les nœuds
  node_security_group_additional_rules = {
    calico_apiserver = {
      description                   = "Plan de controle vers API Calico"
      protocol                      = "tcp"
      from_port                     = 5443
      to_port                       = 5443
      type                          = "ingress"
      source_cluster_security_group = true
    }
    pods_http_entre_noeuds = {
      description = "Pods vers pods sur le port 80 entre noeuds"
      protocol    = "tcp"
      from_port   = 80
      to_port     = 80
      type        = "ingress"
      self        = true
    }
  }
  addons = {
    vpc-cni = {
      before_compute = true
    }
    kube-proxy = {}
    coredns    = {}
  }

  eks_managed_node_groups = {
    nodes = {
      name           = "${var.prefix}-nodes"
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = [var.node_instance_type]

      min_size     = 3
      max_size     = 3
      desired_size = 3

      # EKS choisit la dernière AMI à la création, sans lecture SSM
      use_latest_ami_release_version = false

      launch_template_name            = "${var.prefix}-nodes"
      launch_template_use_name_prefix = false

      iam_role_name            = "${var.prefix}-eks-nodes"
      iam_role_use_name_prefix = false
    }
  }
}
