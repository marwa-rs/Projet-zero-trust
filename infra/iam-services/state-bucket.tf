data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "tfstate" {
  #checkov:skip=CKV_AWS_18:Journalisation des accès, demande un second bucket
  #checkov:skip=CKV_AWS_144:Réplication inter-régions, coût doublé et région unique imposée
  #checkov:skip=CKV_AWS_145:Chiffrement KMS payant, AES256 déjà activé
  #checkov:skip=CKV2_AWS_61:Cycle de vie, tout l'historique de l'état est conservé
  #checkov:skip=CKV2_AWS_62:Notifications, aucun usage pour un bucket d'état
  bucket = "${var.prefix}terraform-state-${data.aws_caller_identity.current.account_id}"

  # Protection : empêche de supprimer ce bucket par erreur
  lifecycle {
    prevent_destroy = true
  }
}

# Garde l'historique de chaque version de l'état
resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Chiffre les fichiers stockés
resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Interdit tout accès public
resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket                  = aws_s3_bucket.tfstate.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

