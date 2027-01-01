terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 3.2"
    }
  }

  # État séparé : les outils du cluster sont détruits avec lui, pas l'OIDC
  backend "s3" {
    bucket       = "pfs-terraform-state-119033255812"
    key          = "platform/helm/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      projet   = "pfs"
      gere_par = "terraform"
    }
  }
}

data "aws_eks_cluster" "plateforme" {
  name = var.cluster_name
}

# Connexion au cluster avec un jeton temporaire demandé à AWS à chaque exécution
provider "helm" {
  kubernetes = {
    host                   = data.aws_eks_cluster.plateforme.endpoint
    cluster_ca_certificate = base64decode(data.aws_eks_cluster.plateforme.certificate_authority[0].data)
    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", var.cluster_name, "--region", var.region]
    }
  }
}
