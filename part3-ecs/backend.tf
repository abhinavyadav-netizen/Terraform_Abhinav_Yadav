terraform {
  backend "s3" {
    bucket       = "tf-assign-state-abhinav-yadav"
    key          = "part3-ecs/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
