terraform {
  backend "s3" {
    bucket         = "lesson-5-tfstate-baa42ba8-e7d6-4e2b-b88c-2593ee218474"
    key            = "lesson-5/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}