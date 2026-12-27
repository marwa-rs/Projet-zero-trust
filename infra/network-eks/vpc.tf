locals {
  # Zones fixées pour que le réseau ne change pas si AWS en ajoute
  azs = ["eu-north-1a", "eu-north-1b"]
}

module "vpc" {
  #checkov:skip=CKV_TF_1:Module du registre officiel Terraform avec une version figée
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.9.0"

  name = "${var.prefix}-vpc"
  cidr = "10.0.0.0/16"
  azs  = local.azs

  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnets = ["10.0.16.0/20", "10.0.32.0/20"]

  enable_nat_gateway   = true
  single_nat_gateway   = true
  enable_dns_hostnames = true

  public_subnet_tags = {
    "kubernetes.io/role/elb" = 1
  }

  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = 1
  }
}
