terraform {
  backend "s3" {
    bucket       = "enterprise-homelab-tfstate-backup"
    key          = "homelab/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

