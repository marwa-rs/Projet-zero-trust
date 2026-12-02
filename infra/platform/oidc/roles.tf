data "aws_caller_identity" "current" {}

locals {
  bucket_etat = "pfs-terraform-state-${data.aws_caller_identity.current.account_id}"
}

# Rôle des Pull Requests : lecture seule, utilisé par terraform plan
data "aws_iam_policy_document" "confiance_plan" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_repo}:pull_request"]
    }
  }
}

resource "aws_iam_role" "plan" {
  name                 = "pfs-github-terraform-plan"
  description          = "Pipeline infrastructure : terraform plan sur les Pull Requests"
  assume_role_policy   = data.aws_iam_policy_document.confiance_plan.json
  max_session_duration = 3600
}

resource "aws_iam_role_policy_attachment" "plan_lecture" {
  role       = aws_iam_role.plan.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# Le verrou de l'état est un fichier .tflock à créer puis supprimer
data "aws_iam_policy_document" "plan_verrou" {
  statement {
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["arn:aws:s3:::${local.bucket_etat}/*.tflock"]
  }
}

resource "aws_iam_role_policy" "plan_verrou" {
  name   = "verrou-etat-terraform"
  role   = aws_iam_role.plan.id
  policy = data.aws_iam_policy_document.plan_verrou.json
}
