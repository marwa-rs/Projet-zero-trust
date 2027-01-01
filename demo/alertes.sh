#!/usr/bin/env bash
# Démo supervision : trois attaques, trois alertes dans Prometheus
set -u

pod=demo-alertes
prometheus=/api/v1/namespaces/monitoring/services/pfs-monitoring-kube-promet-prometheus:9090/proxy
requete='ALERTS%7Balertstate%3D%22firing%22%7D'

trap 'kubectl delete pod "$pod" -n app --ignore-not-found --wait=false > /dev/null 2>&1' EXIT

echo "Cluster : $(kubectl config current-context)"
echo

echo "RBAC : 30 lectures interdites des Secrets"
refus=0
for _ in $(seq 1 90); do
  kubectl get secrets -n app --as=system:serviceaccount:app:deployer 2>&1 | grep -q Forbidden && refus=$((refus + 1))
  [ "$refus" -ge 30 ] && break
done
echo "  $refus refus"

# dry-run=server : Kyverno répond, mais aucun pod n'est créé
echo "Kyverno : un pod privilégié"
if kubectl run demo-privilegie -n app --image=nginx:1.27-alpine --privileged --dry-run=server 2>&1 | grep -q "denied the request"; then
  echo "  refusé"
else
  echo "  PAS REFUSE, vérifier la règle Kyverno"
fi

echo "Falco : lecture de /etc/shadow et outil réseau"
kubectl run "$pod" -n app --image=nginx:1.27-alpine > /dev/null
kubectl wait --for=condition=Ready "pod/$pod" -n app --timeout=120s > /dev/null
kubectl exec -n app "$pod" -- cat /etc/shadow > /dev/null
kubectl exec -n app "$pod" -- nc -h > /dev/null 2>&1
echo "  lancés"
echo

echo "Attente des alertes, 4 minutes au maximum"
manquantes="RefusAccesKubernetes PodRefuseParKyverno DetectionFalco"
for _ in $(seq 1 24); do
  actives=$(kubectl get --raw "$prometheus/api/v1/query?query=$requete" 2>/dev/null)
  reste=""
  for alerte in $manquantes; do
    if grep -q "\"alertname\":\"$alerte\"" <<< "$actives"; then
      echo "OK     $alerte"
    else
      reste="$reste $alerte"
    fi
  done
  manquantes="$reste"
  [ -z "$manquantes" ] && break
  sleep 10
done
echo

if [ -z "$manquantes" ]; then
  echo "Résultat : les trois alertes sont déclenchées"
else
  echo "Résultat : alertes absentes :$manquantes"
  exit 1
fi
