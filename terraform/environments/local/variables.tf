variable "region" {
  description = "AWS region for LocalStack"
  type        = string
  default     = "us-east-1"
}

variable "localstack_endpoint" {
  description = "LocalStack endpoint URL"
  type        = string
  default     = "http://localhost:4566"
}

variable "project" {
  description = "Project name"
  type        = string
  default     = "aws-eks-gitops-lab"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "local"
}
