resource "helm_release" "monitoring" {
  name             = var.release_name
  repository       = "https://prometheus-community.github.io/helm-charts"
  chart            = "kube-prometheus-stack"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = true

  values = [
    file("${path.module}/values.yaml"),
    yamlencode({
      prometheus = {
        prometheusSpec = {
          retention = var.prometheus_retention
        }
      }

      grafana = {
        service = {
          port = var.grafana_service_port
        }
      }
    })
  ]

  wait          = true
  wait_for_jobs = true
  timeout       = 900
}