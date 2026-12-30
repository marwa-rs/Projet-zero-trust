#!/usr/bin/env bash
# Démo ECR : chaque rôle a seulement les droits nécessaires sur les images
set -u

admin="${AWS_PROFILE:-pfs}"
lecture="pfs-lecture"
region="eu-north-1"
compte=$(aws sts get-caller-identity --profile "$admin" --query Account --output text) || exit 1
depots="arn:aws:ecr:${region}:${compte}:repository"
echecs=0

afficher() {
  local attendu="$1" obtenu="$2" description="$3" resultat="OK"
  if [ "$obtenu" != "$attendu" ]; then
    resultat="ECHEC"
    echecs=$((echecs + 1))
  fi
  printf "%-6s attendu: %-9s obtenu: %-9s %s\n" "$resultat" "$attendu" "$obtenu" "$description"
}

# Lecture réelle du dépôt avec le rôle de lecture
lire() {
  local sortie obtenu
  if sortie=$(aws ecr list-images --repository-name "$2" --profile "$lecture" --region "$region" 2>&1); then
    obtenu="autorise"
  elif grep -q "AccessDenied" <<< "$sortie"; then
    obtenu="refuse"
  else
    obtenu="erreur"
  fi
  afficher "$1" "$obtenu" "lire $2"
}

# Simulation par IAM, aucune image n'est modifiée
# La région est précisée, sinon la règle du compte refuse tout
simuler() {
  local decision obtenu
  decision=$(aws iam simulate-principal-policy --profile "$admin" \
    --policy-source-arn "arn:aws:iam::${compte}:role/$2" \
    --action-names "$3" --resource-arns "$4" \
    --context-entries "ContextKeyName=aws:RequestedRegion,ContextKeyValues=${region},ContextKeyType=string" \
    --query "EvaluationResults[0].[EvalDecision,OrganizationsDecisionDetail.AllowedByOrganizations]" --output text 2>/dev/null)
  case "$decision" in
    allowed*True) obtenu="autorise" ;;
    *Deny*True) obtenu="refuse" ;;
    *False) obtenu="bloque" ;;
    *) obtenu="erreur" ;;
  esac
  afficher "$1" "$obtenu" "$5"
}

echo "Rôle de lecture, accès réels"
lire autorise pfs-test-p2
lire refuse pfs-api
echo

echo "Rôle de lecture, simulation"
simuler refuse pfs-ecr-lecture ecr:PutImage "$depots/pfs-test-p2" "envoyer une image dans pfs-test-p2"
simuler refuse pfs-ecr-lecture ecr:BatchDeleteImage "$depots/pfs-test-p2" "supprimer une image de pfs-test-p2"
echo

echo "Rôle du pipeline applicatif, simulation"
simuler autorise pfs-github-ecr-push ecr:PutImage "$depots/pfs-api" "envoyer une image dans pfs-api"
simuler refuse pfs-github-ecr-push ecr:PutImage "$depots/autre-projet" "envoyer une image dans un autre dépôt"
simuler refuse pfs-github-ecr-push ecr:BatchDeleteImage "$depots/pfs-api" "supprimer une image de pfs-api"
echo

if [ "$echecs" -eq 0 ]; then
  echo "Résultat : tous les droits sont conformes"
else
  echo "Résultat : $echecs test(s) en échec"
  exit 1
fi
