terraform {
  backend "s3" {
    encrypt = true

    # Bucket, key, region and DynamoDB table are provided
    # during terraform init using -backend-config.
  }
}