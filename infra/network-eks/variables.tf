variable "region" {
  description = "Région AWS du projet"
  type        = string
  default     = "eu-north-1"
}

variable "prefix" {
  description = "Préfixe des noms de ressources"
  type        = string
  default     = "pfs"
}

variable "kubernetes_version" {
  description = "Version de Kubernetes du cluster EKS"
  type        = string
  default     = "1.37"
}

variable "node_instance_type" {
  description = "Type d'instance EC2 des nœuds"
  type        = string
  default     = "t3.medium"
}
