resource "kubernetes_secret_v1" "repo_credentials" {
  count = var.repo_credentials_revision > 0 ? 1 : 0

  metadata {
    name      = "django-gitops-credentials"
    namespace = var.namespace

    labels = {
      "argocd.argoproj.io/secret-type" = "repo-creds"
    }
  }

  type = "Opaque"

  data_wo = {
    type     = "git"
    url      = var.repo_url
    username = var.repo_credentials.username
    password = var.repo_credentials.token
  }

  data_wo_revision = var.repo_credentials_revision

  depends_on = [helm_release.argocd]
}