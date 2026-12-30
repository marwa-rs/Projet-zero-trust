# Versions relevées sur le cluster le 30 décembre 2026 (helm list -A)
# Valeurs récupérées avec helm get values
# Prérequis : namespaces de k8s/rbac/namespaces.yaml et Secret pfs-grafana-admin

resource "helm_release" "supervision" {
  name       = "pfs-monitoring"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  version    = "94.4.0"
  namespace  = "monitoring"
  values     = [file("${path.module}/valeurs/supervision.yaml")]
}

resource "helm_release" "falco" {
  name       = "falco"
  repository = "https://falcosecurity.github.io/charts"
  chart      = "falco"
  version    = "9.2.2"
  namespace  = "security"
  values     = [file("${path.module}/valeurs/falco.yaml")]
}

# Kyverno en dernier : ses politiques peuvent bloquer des pods
resource "helm_release" "kyverno" {
  name       = "kyverno"
  repository = "https://kyverno.github.io/kyverno/"
  chart      = "kyverno"
  version    = "3.10.0"
  namespace  = "kyverno"

  depends_on = [helm_release.supervision, helm_release.falco]
}
