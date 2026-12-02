locals {
  ecr_push_account = "119033255812"
  ecr_push_region  = "eu-north-1"
  github_repo      = "marwa-rs/Projet-zero-trust"
  github_oidc_sub = "marwa-rs@246994117/Projet-zero-trust@1461656626"
  oidc_provider    = "arn:aws:iam::119033255812:oidc-provider/token.actions.githubusercontent.com"
}

# Qui peut prendre le rôle : le workflow GitHub du dépôt, branche main uniquement
resource "aws_iam_role" "github_ecr_push" {
  name = "pfs-github-ecr-push"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Federated = local.oidc_provider }
      Action    = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          # TEMPORAIRE : branche ibtihal pour ses tests, à retirer avant la PR finale vers main
          "token.actions.githubusercontent.com:sub" = [
            "repo:${local.github_oidc_sub}:ref:refs/heads/main",
            "repo:${local.github_oidc_sub}:ref:refs/heads/ibtihal"
          ]
        }
      }
    }]
  })
}

# Ce que le rôle peut faire : pousser et lire des images dans les dépôts pfs-*
resource "aws_iam_role_policy" "github_ecr_push" {
  name = "pfs-ecr-push"
  role = aws_iam_role.github_ecr_push.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "Connexion"
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Sid    = "PushEtLecture"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = "arn:aws:ecr:${local.ecr_push_region}:${local.ecr_push_account}:repository/pfs-*"
      }
    ]
  })
}

output "role_ecr_push_arn" {
  value = aws_iam_role.github_ecr_push.arn
}

