variable "region" {
  description = "Région AWS du projet"
  type        = string
  default     = "eu-north-1"
}

variable "github_repo" {
  description = "Dépôt GitHub autorisé à utiliser les rôles"
  type        = string
  default     = "marwa-rs/Projet-zero-trust"
}
