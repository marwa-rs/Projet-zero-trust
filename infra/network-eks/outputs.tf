output "vpc_id" {
  description = "Identifiant du VPC"
  value       = module.vpc.vpc_id
}

output "private_subnets" {
  description = "Sous-réseaux privés des nœuds EKS"
  value       = module.vpc.private_subnets
}

output "public_subnets" {
  description = "Sous-réseaux publics"
  value       = module.vpc.public_subnets
}
