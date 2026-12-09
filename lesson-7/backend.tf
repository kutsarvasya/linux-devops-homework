terraform {
  backend "s3" {
    bucket         = "lesson-7-tfstate-39bb3d26-4b81-49b2-ba67-cc924d2ab8bb"
    key            = "lesson-7/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "lesson-7-terraform-locks"
    encrypt        = true
  }
}
