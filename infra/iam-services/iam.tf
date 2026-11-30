# Utilisateur IAM de Marwa pour creer le fournisseur OIDC et les roles du pipeline
resource "aws_iam_user" "marwa" {
  name = "${var.prefix}marwa"
}

# Politique sur l'utilisateur : les groupes IAM sont bloques par une regle du compte
resource "aws_iam_user_policy" "marwa_oidc" {
  name   = "${var.prefix}oidc-et-etat-platform"
  user   = aws_iam_user.marwa.name
  policy = file("${path.module}/policies/pipeline-oidc.json")
}
