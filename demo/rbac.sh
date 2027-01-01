#!/usr/bin/env bash
# Démo RBAC : chaque compte a seulement les droits nécessaires
set -u

echecs=0

# Compare la réponse de Kubernetes à la réponse attendue
verifier() {
  local attendu="$1" compte="$2" description="$3"
  shift 3
  local obtenu resultat
  obtenu=$(kubectl auth can-i "$@" --as="system:serviceaccount:${compte}" 2>/dev/null)
  if [ "$obtenu" = "$attendu" ]; then
    resultat="OK"
  else
    resultat="ECHEC"
    echecs=$((echecs + 1))
  fi
  printf "%-6s attendu: %-4s obtenu: %-7s %-17s %s\n" \
    "$resultat" "$attendu" "${obtenu:-erreur}" "$compte" "$description"
}

echo "Cluster : $(kubectl config current-context)"
echo

echo "Compte de déploiement"
verifier yes app:deployer "déployer dans app" create deployments -n app
verifier no app:deployer "supprimer dans monitoring" delete deployments -n monitoring
verifier no app:deployer "lire les Secrets de app" get secrets -n app
echo

echo "Compte d'audit"
verifier yes security:auditor "lister tous les pods" list pods -A
verifier no security:auditor "supprimer un pod" delete pods -n app
verifier no security:auditor "lire tous les Secrets" get secrets -A
echo

echo "Compte de l'application"
verifier no app:app-sa "lister les pods de app" list pods -n app
verifier no app:app-sa "lire les Secrets de app" get secrets -n app
echo

if [ "$echecs" -eq 0 ]; then
  echo "Résultat : tous les droits sont conformes"
else
  echo "Résultat : $echecs test(s) en échec"
  exit 1
fi
