# Utilisateur IAM de Marwa pour creer le fournisseur OIDC et les roles du pipeline
resource "aws_iam_user" "marwa" {
  #checkov:skip=CKV_AWS_273:Pas d'IAM Identity Center sur ce compte etudiant, utilisateur temporaire supprime en fin de projet
  name = "${var.prefix}marwa"
}

# Politique sur l'utilisateur : les groupes IAM sont bloques par une regle du compte
resource "aws_iam_user_policy" "marwa_oidc" {
  #checkov:skip=CKV_AWS_40:La creation de groupes IAM est refusee par une SCP du compte, politique attachee directement a l'utilisateur
  name   = "${var.prefix}oidc-et-etat-platform"
  user   = aws_iam_user.marwa.name
  policy = file("${path.module}/policies/pipeline-oidc.json")
}

# Utilisateur d'Imane pour le reseau et le cluster EKS
resource "aws_iam_user" "imane" {
  #checkov:skip=CKV_AWS_273:Pas d'IAM Identity Center sur ce compte etudiant, utilisateur temporaire supprime en fin de projet
  name = "${var.prefix}imane"
}

resource "aws_iam_policy" "imane_eks" {
  name   = "${var.prefix}reseau-eks"
  policy = file("${path.module}/policies/network-eks.json")
}

# Politique rattachee a l'utilisateur : les groupes IAM sont bloques par une regle du compte
resource "aws_iam_user_policy_attachment" "imane_eks" {
  #checkov:skip=CKV_AWS_40:La creation de groupes IAM est refusee par une SCP du compte, politique attachee directement a l'utilisateur
  user       = aws_iam_user.imane.name
  policy_arn = aws_iam_policy.imane_eks.arn
}

# Connexion de Marwa au cluster EKS avec kubectl, ses droits dans le cluster viennent des access entries
resource "aws_iam_user_policy" "marwa_eks" {
  #checkov:skip=CKV_AWS_40:La creation de groupes IAM est refusee par une SCP du compte, politique attachee directement a l'utilisateur
  name = "${var.prefix}connexion-eks"
  user = aws_iam_user.marwa.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "DescriptionDuCluster"
        Effect   = "Allow"
        Action   = "eks:DescribeCluster"
        Resource = "arn:aws:eks:${var.region}:${data.aws_caller_identity.current.account_id}:cluster/${var.prefix}eks"
      },
      {
        # AWS ne permet pas de limiter cette action a un cluster
        Sid      = "ListeDesClusters"
        Effect   = "Allow"
        Action   = "eks:ListClusters"
        Resource = "*"
      }
    ]
  })
}
