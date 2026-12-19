variable "ecr_name" {
  description = "Name of the ECR repository"
  type        = string
  nullable    = false
}

variable "scan_on_push" {
  description = "Enable image scanning when images are pushed"
  type        = bool
  default     = true
  nullable    = false
}

variable "image_tag_mutability" {
  description = "Control whether existing image tags can be overwritten"
  type        = string
  default     = "IMMUTABLE"
  nullable    = false

  validation {
    condition = contains(
      ["MUTABLE", "IMMUTABLE"],
      var.image_tag_mutability
    )
    error_message = "Image tag mutability must be MUTABLE or IMMUTABLE."
  }
}

variable "untagged_retention_days" {
  description = "Number of days to retain untagged images after push"
  type        = number
  default     = 7
  nullable    = false

  validation {
    condition = (
      var.untagged_retention_days >= 1 &&
      floor(var.untagged_retention_days) == var.untagged_retention_days
    )
    error_message = "Retention period must be a positive integer."
  }
}

variable "force_delete" {
  description = "Allow deletion of a repository containing images"
  type        = bool
  default     = false
  nullable    = false
}