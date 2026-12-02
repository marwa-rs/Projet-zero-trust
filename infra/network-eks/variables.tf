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
