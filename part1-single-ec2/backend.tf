terraform {
  backend "s3" {
    bucket       = "tf-assign-state-abhinav-yadav"
    key          = "part1-single-ec2/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
