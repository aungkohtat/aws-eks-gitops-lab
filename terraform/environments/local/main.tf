locals {
  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

module "s3" {
  source = "../../modules/s3"

  bucket_name = "${var.project}-artifacts-${var.environment}"
  tags        = local.tags
}

module "iam" {
  source = "../../modules/iam"

  project     = var.project
  environment = var.environment
  tags        = local.tags
}

module "secrets" {
  source = "../../modules/secrets-manager"

  project     = var.project
  environment = var.environment
  secrets = {
    "database/credentials" = jsonencode({
      username = "admin"
      password = "localstack-lab-password"
      host     = "localhost"
      port     = 5432
    })
    "app/api-key" = jsonencode({
      key = "local-test-api-key-12345"
    })
  }
  tags = local.tags
}
