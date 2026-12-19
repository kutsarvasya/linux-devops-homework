resource "helm_release" "argocd" {
  name             = var.release_name
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = true

  values = [
    file("${path.module}/values.yaml")
  ]

  wait    = true
  timeout = 900
}
locals {
  app_values = yamldecode(
    file("${path.module}/charts/values.yaml")
  )
}

resource "helm_release" "argocd_applications" {
  count = var.enable_application ? 1 : 0

  name      = "argocd-applications"
  chart     = "${path.module}/charts"
  namespace = var.namespace

  values = [
    yamlencode({
      repositories = [
        merge(local.app_values.repositories[0], {
          url = var.repo_url
        })
      ]

      applications = [
        merge(local.app_values.applications[0], {
          repoURL        = var.repo_url
          targetRevision = var.target_revision
          path           = var.chart_path

          destination = merge(
            local.app_values.applications[0].destination,
            {
              namespace = var.app_namespace
            }
          )
        })
      ]
    })
  ]

  wait    = true
  timeout = 300

  depends_on = [
    helm_release.argocd,
    kubernetes_secret_v1.repo_credentials
  ]
}
