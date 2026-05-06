# state.tf
terraform {
  backend "s3" {
    bucket       = "mini-devops-project"
    key          = "flip-route.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
