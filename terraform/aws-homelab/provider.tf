terraform {

  required_version = ">= 1.0"

  required_providers {

    aws = {

      source = "hashicorp/aws"

      version = "~>6.0"

    }

  }

}

provider "aws" {

  region = "us-east-1"

  profile = "terraform-homelab"
}


variable "project_name" {
  description = "Name of the DevOps homelab project"
  type        = string
  default     = "enterprise-hybrid-devops"
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.10.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)

  default = [
    "10.10.1.0/24",
    "10.10.2.0/24"
  ]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)

  default = [
    "10.10.11.0/24",
    "10.10.12.0/24"
  ]
}  

