resource "aws_iam_role" "jenkins_agent" {
  name = "lesson-8-9-jenkins-agent-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "pods.eks.amazonaws.com"
        }
        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
        Condition = {
          StringEquals = {
            "aws:RequestTag/eks-cluster-arn"            = module.eks.cluster_arn
            "aws:RequestTag/kubernetes-namespace"       = module.jenkins.jenkins_namespace
            "aws:RequestTag/kubernetes-service-account" = "jenkins-agent"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "jenkins_ecr" {
  name = "lesson-8-9-jenkins-ecr-push"
  role = aws_iam_role.jenkins_agent.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "ecr:GetAuthorizationToken"
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:CompleteLayerUpload",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:PutImage",
          "ecr:BatchGetImage"
        ]
        Resource = module.ecr.repository_arn
      }
    ]
  })
}

resource "aws_eks_pod_identity_association" "jenkins_agent" {
  cluster_name    = module.eks.cluster_name
  namespace       = module.jenkins.jenkins_namespace
  service_account = "jenkins-agent"
  role_arn        = aws_iam_role.jenkins_agent.arn

  depends_on = [
    aws_iam_role_policy.jenkins_ecr,
    module.jenkins
  ]
}