output "s3_bucket_name" {
  description = "Name of the S3 bucket"
  value       = module.s3.bucket_name
}

output "s3_bucket_arn" {
  description = "ARN of the S3 bucket"
  value       = module.s3.bucket_arn
}

output "iam_role_arn" {
  description = "ARN of the lab IAM role"
  value       = module.iam.role_arn
}

output "secret_arns" {
  description = "ARNs of created secrets"
  value       = module.secrets.secret_arns
}
