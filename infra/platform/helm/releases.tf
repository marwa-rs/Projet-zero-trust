# Outils de la plateforme installés sur le cluster EKS
# Avant l'apply : namespaces de k8s/rbac/namespaces.yaml et Secret pfs-grafana-admin
# Après l'apply : alertes et tableau de bord de k8s/monitoring, avec kubectl

resource "helm_release" "supervision" {
  name       = "pfs-monitoring"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  version    = "94.4.0"
  namespace  = "monitoring"
  values     = [file("${path.module}/../../../k8s/monitoring/values-eks.yaml")]
}

resource "helm_release" "falco" {
  name       = "falco"
  repository = "https://falcosecurity.github.io/charts"
  chart      = "falco"
  version    = "9.2.2"
  namespace  = "security"

  # Réglages et règles PFS d'Imane, lus depuis k8s/falco
  values = [
    file("${path.module}/../../../k8s/falco/values-eks.yaml"),
    yamlencode({
      customRules = {
        "pfs-rules.yaml" = file("${path.module}/../../../k8s/falco/pfs-rules.yaml")
      }
    }),
  ]

  # Le ServiceMonitor de Falco a besoin du type installé par la supervision
  depends_on = [helm_release.supervision]
}

# Installé en dernier : ses politiques peuvent bloquer des pods
resource "helm_release" "kyverno" {
  name             = "kyverno"
  repository       = "https://kyverno.github.io/kyverno/"
  chart            = "kyverno"
  version          = "3.10.0"
  namespace        = "kyverno"
  create_namespace = true
  values           = [file("${path.module}/valeurs/kyverno.yaml")]

  depends_on = [helm_release.supervision, helm_release.falco]
}
