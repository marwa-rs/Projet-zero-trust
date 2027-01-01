variable "region" {
  description = "Région AWS du projet"
  type        = string
  default     = "eu-north-1"
}

variable "cluster_name" {
  description = "Nom du cluster EKS créé dans infra/network-eks"
  type        = string
  default     = "pfs-eks"
}
