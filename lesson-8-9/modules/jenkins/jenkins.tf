resource "kubernetes_storage_class_v1" "jenkins" {
  metadata {
    name = "jenkins-gp3"
  }

  storage_provisioner    = "ebs.csi.aws.com"
  reclaim_policy         = "Delete"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true

  parameters = {
    type      = "gp3"
    encrypted = "true"
  }
}

resource "helm_release" "jenkins" {
  name             = var.release_name
  repository       = "https://charts.jenkins.io"
  chart            = "jenkins"
  version          = var.chart_version
  namespace        = var.namespace
  create_namespace = true

  values = [
    file("${path.module}/values.yaml"),
    yamlencode({
      persistence = {
        storageClass = kubernetes_storage_class_v1.jenkins.metadata[0].name
        size         = var.storage_size
      }
    })
  ]

  wait    = true
  timeout = 900

  depends_on = [
    kubernetes_storage_class_v1.jenkins
  ]
}