# Calico

Calico fournit le réseau des pods et applique les NetworkPolicies du projet.

Version : vX.Y.Z (fichiers d'installation dans install/)

## Installation sur le cluster local kind

Le cluster doit être créé sans CNI par défaut (voir k8s/kind/kind-config.yaml).

kubectl create -f install/operator-crds.yaml
kubectl create -f install/tigera-operator.yaml
kubectl create -f install/custom-resources.yaml

## Vérification

kubectl get tigerastatus
kubectl get nodes

Tous les composants doivent être AVAILABLE et tous les nœuds Ready.

Le CIDR de custom-resources.yaml (192.168.0.0/16) doit être identique au podSubnet de kind.
