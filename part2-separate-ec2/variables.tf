variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Prefix used in resource names"
  type        = string
  default     = "tf-assign"
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
  type        = string
  default     = "10.20.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Public subnets (one per availability zone)"
  type        = list(string)
  default     = ["10.20.1.0/24", "10.20.2.0/24"]
}

variable "instance_type" {
  description = "EC2 instance type for both instances"
  type        = string
  default     = "t3.micro"
}

variable "repo_url" {
  description = "Public Git repository with the backend/ and frontend/ code"
  type        = string
  default     = "https://github.com/abhinavyadav-netizen/Terraform_Abhinav_Yadav.git"
}

variable "repo_branch" {
  description = "Branch to clone"
  type        = string
  default     = "main"
}

variable "mongo_uri" {
  description = "MongoDB Atlas connection string (set it in terraform.tfvars)"
  type        = string
  sensitive   = true
}

variable "db_name" {
  description = "MongoDB database name"
  type        = string
  default     = "flask_assignment"
}
