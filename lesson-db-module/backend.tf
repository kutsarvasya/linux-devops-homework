terraform {
  backend "s3" {
    key            = "lesson-db-module/terraform.tfstate"
    region         = "eu-central-1"
    encrypt        = true
    use_lockfile   = true
    dynamodb_table = "lesson-db-terraform-locks"
  }
}