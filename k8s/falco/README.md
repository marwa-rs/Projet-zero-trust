# Falco

Falco détecte les comportements suspects dans les conteneurs en lisant les appels système (pilote modern_ebpf).

Version : chart falcosecurity/falco 9.2.2, Falco 0.45.2
Namespace : security

## Installation sur le cluster local kind

helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update
helm install falco falcosecurity/falco --namespace security --create-namespace --version 9.2.2 -f values-kind.yaml

Vérification : un pod falco par nœud en 2/2 Running, et la ligne "Opening 'syscall' source with modern BPF probe" dans les logs.

kubectl logs -n security -l app.kubernetes.io/name=falco -c falco --tail=15

## Test des règles par défaut

kubectl run test-falco --image=nginx:1.27-alpine

Shell dans un conteneur (règle Terminal shell in container, priorité Notice) :
kubectl exec -it test-falco -- sh
kubectl logs -n security -l app.kubernetes.io/name=falco -c falco --since=5m | grep -i shell

Lecture de /etc/shadow (règle Read sensitive file untrusted, priorité Warning) :
kubectl exec test-falco -- cat /etc/shadow
kubectl logs -n security -l app.kubernetes.io/name=falco -c falco --since=5m | grep -i sensitive

Nettoyage : kubectl delete pod test-falco

## Remarque sur kind

Les nœuds kind partagent le noyau de la machine hôte : chaque pod Falco voit tous les conteneurs, donc une alerte apparaît une fois par nœud. Seul le Falco du nœud du pod remplit les champs Kubernetes. Sur EKS, chaque nœud a son propre noyau.

## Règles du projet (pfs-rules.yaml)

Règle « Outil réseau lancé dans un conteneur » : alerte Warning quand nc, nmap, socat ou tcpdump est lancé dans un conteneur (reconnaissance réseau, MITRE ATT&CK Discovery).
Exception sur la règle « Contact K8S API Server From Container » : les namespaces tigera-operator et calico-system parlent normalement à l'API Kubernetes.

Chargement :
helm upgrade falco falcosecurity/falco --namespace security --version 9.2.2 -f values-kind.yaml --set-file 'customRules.pfs-rules\.yaml=pfs-rules.yaml'

Test :
kubectl exec test-falco -- nc -h
kubectl logs -n security -l app.kubernetes.io/name=falco -c falco --since=5m | grep -i outil
