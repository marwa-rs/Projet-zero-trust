output "oidc_provider_arn" {
  description = "ARN du fournisseur OIDC, utilisé par les rôles des pipelines"
  value       = aws_iam_openid_connect_provider.github.arn
}
