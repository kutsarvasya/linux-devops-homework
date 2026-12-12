terraform {
  backend "s3" {
    bucket         = "lesson-8-9-tfstate-c899e434-b721-4151-a7ea-0c8cac650e52"
    key            = "lesson-8-9/terraform.tfstate"
    region         = "eu-central-1"
    dynamodb_table = "lesson-8-9-terraform-locks"
    use_lockfile   = true
    encrypt        = true
  }
}