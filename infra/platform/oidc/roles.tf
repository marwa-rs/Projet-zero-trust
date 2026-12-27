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
      # Pull Requests, et branche main pour la détection de dérive
      values = [
        "repo:${var.github_repo}:pull_request",
        "repo:${var.github_repo}:ref:refs/heads/main",
      ]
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
# Rôle de la branche main : création de l'infrastructure, utilisé par terraform apply
data "aws_iam_policy_document" "confiance_apply" {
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
      values   = ["repo:${var.github_repo}:ref:refs/heads/main"]
    }
  }
}

resource "aws_iam_role" "apply" {
  name                 = "pfs-github-terraform-apply"
  description          = "Pipeline infrastructure : terraform apply après fusion sur main"
  assume_role_policy   = data.aws_iam_policy_document.confiance_apply.json
  max_session_duration = 3600
}

# Tous les services sauf IAM, Organizations et la gestion du compte
resource "aws_iam_role_policy_attachment" "apply_services" {
  role       = aws_iam_role.apply.name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

# IAM limité aux ressources du projet, dont le nom commence par pfs-
data "aws_iam_policy_document" "apply_iam" {
  #checkov:skip=CKV_AWS_356:Lecture IAM seule sur toutes les ressources, certaines actions List ne se limitent pas par ressource
  statement {
    sid       = "LectureIAM"
    actions   = ["iam:Get*", "iam:List*"]
    resources = ["*"]
  }

  statement {
    sid     = "GestionIAMProjet"
    actions = ["iam:*"]
    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/pfs-*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:user/pfs-*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:policy/pfs-*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:instance-profile/pfs-*",
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:oidc-provider/oidc.eks.${var.region}.amazonaws.com/*",
    ]
  }
  # Le pipeline ne peut pas créer de clés permanentes ni de mot de passe console
  statement {
    sid    = "PasDeClesPermanentes"
    effect = "Deny"
    actions = [
      "iam:CreateAccessKey",
      "iam:UpdateAccessKey",
      "iam:CreateLoginProfile",
      "iam:UpdateLoginProfile",
    ]
    resources = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:user/*"]
  }

  # Le pipeline ne peut pas modifier ses propres rôles ni le fournisseur GitHub
  statement {
    sid         = "ProtectionAccesPipeline"
    effect      = "Deny"
    not_actions = ["iam:Get*", "iam:List*"]
    resources = [
      "arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/pfs-github-terraform-*",
      aws_iam_openid_connect_provider.github.arn,
    ]
  }
}

resource "aws_iam_role_policy" "apply_iam" {
  name   = "iam-ressources-projet"
  role   = aws_iam_role.apply.id
  policy = data.aws_iam_policy_document.apply_iam.json
}
