variable "aws_region" {
  description = "AWS region to create the lab resources in."
  type        = string
  default     = "us-east-1"
}

variable "bucket_name" {
  description = "Name for the S3 bucket. Leave empty to derive a unique name from the account ID."
  type        = string
  default     = ""
}

variable "project_name" {
  description = "Name used for the IAM role and as the Project tag."
  type        = string
  default     = "devops-lab-demo"
}
