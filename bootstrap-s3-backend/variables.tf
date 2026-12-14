variable "aws_region" {
  description = "AWS region for the state bucket"
  type        = string
  default     = "ap-south-1"
}

variable "state_bucket_name" {
  description = "Globally unique name of the S3 bucket for Terraform state"
  type        = string
  default     = "tf-assign-state-abhinav-yadav"
}
