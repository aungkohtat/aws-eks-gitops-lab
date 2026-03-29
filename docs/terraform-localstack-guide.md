# Terraform with LocalStack Guide

How to configure and run Terraform against LocalStack for local AWS resource testing.

## Table of Contents

- [Overview](#overview)
- [Environment Setup](#environment-setup)
- [Running Terraform](#running-terraform)
- [Modules Available](#modules-available)
- [Adding New Modules](#adding-new-modules)
- [AWS CLI with LocalStack](#aws-cli-with-localstack)
- [Common Errors and Fixes](#common-errors-and-fixes)

---

## Overview

Terraform in this lab targets **LocalStack** instead of real AWS. This allows you to:

- Test Terraform modules without cloud costs
- Validate resource configurations locally
- Practice IaC workflows safely

### How It Works

```
terraform plan/apply
        │
        ▼
AWS Provider → endpoints override
        │
        ▼
http://localhost:4566 (LocalStack)
        │
        ▼
Emulated AWS services (S3, IAM, Secrets Manager...)
```

---

## Environment Setup

### direnv Configuration

The project uses `direnv` to automatically set AWS credentials when you `cd` into the project:

```bash
# .envrc (auto-loaded by direnv)
export LOCALSTACK_AUTH_TOKEN=$(security find-generic-password -s "localstack-auth-token" -w 2>/dev/null || echo "")
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1
export AWS_ENDPOINT_URL=http://localhost:4566
```

### First Time Setup

```bash
# If .envrc doesn't exist, run bootstrap
./scripts/bootstrap.sh

# Allow direnv to load
direnv allow
```

### Verify Environment

```bash
# Check variables are set
echo $AWS_ACCESS_KEY_ID      # should print: test
echo $AWS_ENDPOINT_URL       # should print: http://localhost:4566
```

### Important: Do NOT Use AWS_PROFILE

LocalStack uses dummy credentials (`test`/`test`), not real AWS profiles.

**Wrong** (causes `failed to get shared config profile` error):

```bash
export AWS_PROFILE=localstack  # DON'T do this
```

**Correct** (use direct credentials):

```bash
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
```

### Terraform Provider Configuration

The provider in `terraform/environments/local/providers.tf` is pre-configured:

```hcl
provider "aws" {
  access_key = "test"
  secret_key = "test"
  region     = "us-east-1"

  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true

  endpoints {
    s3             = "http://localhost:4566"
    iam            = "http://localhost:4566"
    sts            = "http://localhost:4566"
    secretsmanager = "http://localhost:4566"
    # ... more services
  }
}
```

The `skip_*` flags are required because LocalStack doesn't implement full AWS auth.

---

## Running Terraform

### Prerequisites

LocalStack must be running:

```bash
task localstack:start
```

### Commands

```bash
# Initialize (downloads providers)
task tf:init

# Preview changes
task tf:plan

# Apply changes
task tf:apply

# Check outputs
cd terraform/environments/local
terraform output

# Destroy everything
task tf:destroy
```

### Expected `task tf:plan` Output

```
Plan: 8 to add, 0 to change, 0 to destroy.

Changes to Outputs:
  + iam_role_arn  = (known after apply)
  + s3_bucket_arn = (known after apply)
  + s3_bucket_name = "aws-eks-gitops-lab-artifacts-local"
  + secret_arns   = (known after apply)
```

### Expected `task tf:apply` Output

```
Apply complete! Resources: 8 added, 0 changed, 0 destroyed.

Outputs:
  iam_role_arn   = "arn:aws:iam::000000000000:role/aws-eks-gitops-lab-local-role"
  s3_bucket_arn  = "arn:aws:s3:::aws-eks-gitops-lab-artifacts-local"
  s3_bucket_name = "aws-eks-gitops-lab-artifacts-local"
  secret_arns    = {
    "app/api-key"            = "arn:aws:secretsmanager:us-east-1:000000000000:secret:..."
    "database/credentials"   = "arn:aws:secretsmanager:us-east-1:000000000000:secret:..."
  }
```

---

## Modules Available

### S3 Module

Creates a versioned, encrypted S3 bucket with public access blocked.

```
terraform/modules/s3/
├── main.tf        # Bucket + versioning + encryption + public access block
├── variables.tf   # bucket_name, tags
└── outputs.tf     # bucket_name, bucket_arn
```

Verify after apply:

```bash
aws --endpoint-url=http://localhost:4566 s3 ls
```

### IAM Module

Creates an IAM role with S3 and Secrets Manager permissions.

```
terraform/modules/iam/
├── main.tf        # Role + assume role policy + permissions policy
├── variables.tf   # project, environment, tags
└── outputs.tf     # role_arn, role_name
```

Verify after apply:

```bash
aws --endpoint-url=http://localhost:4566 iam list-roles | jq '.Roles[].RoleName'
```

### Secrets Manager Module

Creates secrets dynamically from a map.

```
terraform/modules/secrets-manager/
├── main.tf        # Secret + secret version (for_each)
├── variables.tf   # project, environment, secrets map, tags
└── outputs.tf     # secret_arns, secret_names
```

Verify after apply:

```bash
# List secrets
aws --endpoint-url=http://localhost:4566 secretsmanager list-secrets | jq '.SecretList[].Name'

# Read a secret
aws --endpoint-url=http://localhost:4566 secretsmanager get-secret-value \
  --secret-id "aws-eks-gitops-lab/local/database/credentials" | jq -r '.SecretString'
```

---

## Adding New Modules

### Step 1: Create Module Directory

```bash
mkdir -p terraform/modules/sqs
```

### Step 2: Write Module Files

```hcl
# terraform/modules/sqs/main.tf
resource "aws_sqs_queue" "this" {
  name = var.queue_name
  tags = var.tags
}
```

```hcl
# terraform/modules/sqs/variables.tf
variable "queue_name" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
```

```hcl
# terraform/modules/sqs/outputs.tf
output "queue_url" {
  value = aws_sqs_queue.this.url
}
```

### Step 3: Reference in Local Environment

Add to `terraform/environments/local/main.tf`:

```hcl
module "sqs" {
  source     = "../../modules/sqs"
  queue_name = "${var.project}-events-${var.environment}"
  tags       = local.tags
}
```

### Step 4: Add Endpoint to Provider

If the service isn't already in `providers.tf`, add it:

```hcl
endpoints {
  sqs = "http://localhost:4566"
  # ... existing endpoints
}
```

### Step 5: Apply

```bash
task tf:init    # re-init to pick up new module
task tf:plan
task tf:apply
```

---

## AWS CLI with LocalStack

### Using --endpoint-url

```bash
aws --endpoint-url=http://localhost:4566 s3 ls
aws --endpoint-url=http://localhost:4566 iam list-roles
aws --endpoint-url=http://localhost:4566 secretsmanager list-secrets
```

### Using AWS_ENDPOINT_URL (Simpler)

If direnv is loaded (`.envrc` sets `AWS_ENDPOINT_URL`):

```bash
# No --endpoint-url needed
aws s3 ls
aws iam list-roles
aws secretsmanager list-secrets
```

### Using awslocal (Simplest)

```bash
pip install awscli-local

awslocal s3 ls
awslocal iam list-roles
awslocal secretsmanager list-secrets
```

---

## Common Errors and Fixes

### Error: `failed to get shared config profile, localstack`

**Cause:** `AWS_PROFILE=localstack` is set but the profile doesn't exist in `~/.aws/config`.

**Fix:** Use direct credentials instead of a profile:

```bash
# In .envrc — use this:
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test

# NOT this:
export AWS_PROFILE=localstack
```

Then reload:

```bash
direnv allow
```

### Error: `dial tcp: connection refused`

**Cause:** LocalStack is not running.

**Fix:**

```bash
task localstack:start
localstack wait -t 30
```

### Error: `NoSuchBucket` or resource not found

**Cause:** Terraform state exists but LocalStack was restarted (data is ephemeral).

**Fix:**

```bash
# Clear state and re-apply
cd terraform/environments/local
rm -f terraform.tfstate terraform.tfstate.backup
task tf:init
task tf:apply
```

### Error: `Module not installed`

**Cause:** New module added but `terraform init` not re-run.

**Fix:**

```bash
task tf:init
```

### Error: `Invalid provider configuration`

**Cause:** Missing endpoint for a service.

**Fix:** Add the service endpoint to `providers.tf`:

```hcl
endpoints {
  your_service = "http://localhost:4566"
}
```

### Terraform State Management

LocalStack data is **ephemeral** — it resets when the container restarts. The Terraform state file will be out of sync after restart.

Best practice:

```bash
# After LocalStack restart, clean state and re-apply
cd terraform/environments/local
rm -f terraform.tfstate terraform.tfstate.backup
task tf:init
task tf:apply
```

Or add a Taskfile command:

```bash
task tf:destroy
task tf:apply
```
