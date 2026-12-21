variable "region" {
  description = "Région AWS du projet"
  type        = string
  default     = "eu-north-1"
}

variable "github_repo" {
  description = "Dépôt GitHub autorisé, avec les identifiants du compte et du dépôt (format sub immuable)"
  type        = string
  default     = "marwa-rs@246994117/Projet-zero-trust@1461656626"
}
