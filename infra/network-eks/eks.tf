module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.30.2"

  name               = "${var.prefix}-eks"
  kubernetes_version = var.kubernetes_version

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  endpoint_public_access                   = true
  enable_cluster_creator_admin_permissions = true

  iam_role_name            = "${var.prefix}-eks-cluster"
  iam_role_use_name_prefix = false

  # Chiffrement par défaut d'AWS, pas de clé KMS dédiée (coût)
  create_kms_key    = false
  encryption_config = null

  # Pas de logs du plan de contrôle (coût), la détection est faite par Falco
  enabled_log_types           = []
  create_cloudwatch_log_group = false

  enable_irsa = false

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

      min_size     = 2
      max_size     = 2
      desired_size = 2

      # EKS choisit la dernière AMI à la création, sans lecture SSM
      use_latest_ami_release_version = false

      launch_template_name            = "${var.prefix}-nodes"
      launch_template_use_name_prefix = false

      iam_role_name            = "${var.prefix}-eks-nodes"
      iam_role_use_name_prefix = false
    }
  }
}
