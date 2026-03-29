# LocalStack Setup Guide

Complete guide for installing, authenticating, and running LocalStack on macOS.

## Table of Contents

- [What is LocalStack](#what-is-localstack)
- [Installation](#installation)
- [Authentication](#authentication)
- [Running LocalStack](#running-localstack)
- [AWS CLI Configuration](#aws-cli-configuration)
- [Verify Services](#verify-services)
- [Using with Terraform](#using-with-terraform)
- [Common Commands](#common-commands)
- [Troubleshooting](#troubleshooting)

## What is LocalStack

LocalStack is a fully functional local AWS cloud emulator. It allows you to develop and test AWS applications offline without incurring any cloud costs.

**Supported AWS services (free tier):**

| Service | Description |
|---------|-------------|
| S3 | Object storage |
| SQS | Message queuing |
| SNS | Pub/sub messaging |
| IAM | Identity and access management |
| CloudFormation | Infrastructure provisioning |
| Lambda | Serverless functions |
| DynamoDB | NoSQL database |
| CloudWatch | Monitoring and logs |

**Pro-only services (requires auth token):**

| Service | Description |
|---------|-------------|
| Secrets Manager | Secret storage and rotation |
| EKS | Kubernetes service |
| RDS | Relational databases |
| ECS | Container orchestration |
| ElastiCache | In-memory caching |
| API Gateway v2 | HTTP/WebSocket APIs |

## Installation

### Prerequisites

- macOS with Homebrew
- Docker runtime (Docker Desktop or Colima)

### Install via Homebrew

```bash
brew install localstack/tap/localstack-cli
```

### Verify Installation

```bash
localstack --version
```

Expected output:

```
2026.x.x
```

### Install Python Wrapper (optional)

The `awslocal` wrapper automatically routes AWS CLI commands to LocalStack:

```bash
pip install awscli-local
```

Usage:

```bash
# Instead of: aws --endpoint-url=http://localhost:4566 s3 ls
# Just use:
awslocal s3 ls
```

## Authentication

### Option 1: macOS Keychain (Recommended - Most Secure)

Store your auth token in the encrypted macOS Keychain:

```bash
# Store token securely
security add-generic-password -a "$USER" -s "localstack-auth-token" -w "YOUR_TOKEN_HERE"
```

Verify it was stored:

```bash
# Retrieve token (will print to terminal)
security find-generic-password -s "localstack-auth-token" -w
```

Set up auto-loading with direnv:

```bash
# Create .envrc in project root
cat > .envrc << 'EOF'
export LOCALSTACK_AUTH_TOKEN=$(security find-generic-password -s "localstack-auth-token" -w)
EOF

# Allow direnv to load it
direnv allow
```

**Why this is the best approach:**

- Token is encrypted in macOS Keychain
- No plaintext secrets in files
- Auto-loads when you `cd` into the project
- `.envrc` contains no actual secrets (safe pattern)

### Option 2: LocalStack CLI Auth

```bash
# Interactive (prompts for token)
localstack auth set-token

# Or provide token directly
localstack auth set-token YOUR_TOKEN_HERE
```

Verify authentication:

```bash
localstack auth whoami
```

Expected output:

```
{
  "username": "your-username",
  "org": "your-org",
  "plan": "pro"
}
```

### Option 3: Environment Variable (Simple)

Add to your shell profile:

```bash
# Add to ~/.zshrc
echo 'export LOCALSTACK_AUTH_TOKEN="YOUR_TOKEN_HERE"' >> ~/.zshrc
source ~/.zshrc
```

> **Warning:** This stores the token in plaintext in your shell config. Use Option 1 for better security.

### Update Token

If your token expires or changes:

```bash
# Keychain method
security delete-generic-password -s "localstack-auth-token"
security add-generic-password -a "$USER" -s "localstack-auth-token" -w "NEW_TOKEN_HERE"

# CLI method
localstack auth set-token NEW_TOKEN_HERE
```

### Remove Token

```bash
# Keychain method
security delete-generic-password -s "localstack-auth-token"

# CLI method — remove config
rm -rf ~/.localstack
```

## Running LocalStack

### Start (Background)

```bash
localstack start -d
```

Expected output:

```
     __                     _______ __             __
    / /   ____  _________ _/ / ___// /_____ ______/ /__
   / /   / __ \/ ___/ __ `/ /\__ \/ __/ __ `/ ___/ //_/
  / /___/ /_/ / /__/ /_/ / /___/ / /_/ /_/ / /__/ ,<
 /_____/\____/\___/\__,_/_//____/\__/\__,_/\___/_/|_|

 LocalStack (2026.x.x)

[✓] Starting LocalStack in Docker mode...
```

### Wait for Ready

```bash
localstack wait -t 30
```

This blocks until LocalStack is fully ready (up to 30 seconds).

### Check Status

```bash
localstack status
```

### Check Service Health

```bash
curl -s http://localhost:4566/_localstack/health | jq .
```

Expected output:

```json
{
  "services": {
    "s3": "available",
    "sqs": "available",
    "iam": "available",
    "secretsmanager": "available"
  }
}
```

### Stop

```bash
localstack stop
```

### View Logs

```bash
localstack logs
```

Follow logs in real-time:

```bash
localstack logs -f
```

## AWS CLI Configuration

### Create a LocalStack Profile

```bash
aws configure --profile localstack
```

Enter the following values:

```
AWS Access Key ID:     test
AWS Secret Access Key: test
Default region name:   us-east-1
Default output format: json
```

### Use the Profile

```bash
# With --endpoint-url
aws --endpoint-url=http://localhost:4566 --profile localstack s3 ls

# Or set as default
export AWS_PROFILE=localstack
export AWS_ENDPOINT_URL=http://localhost:4566
aws s3 ls
```

### Using awslocal (Recommended)

If you installed `awscli-local`:

```bash
# No need for --endpoint-url or --profile
awslocal s3 ls
awslocal s3 mb s3://my-bucket
awslocal secretsmanager create-secret --name my-secret --secret-string "password123"
```

## Verify Services

### Test S3

```bash
# Create bucket
awslocal s3 mb s3://test-bucket

# Upload file
echo "hello" > /tmp/test.txt
awslocal s3 cp /tmp/test.txt s3://test-bucket/

# List objects
awslocal s3 ls s3://test-bucket/

# Clean up
awslocal s3 rb s3://test-bucket --force
```

### Test Secrets Manager (Pro)

```bash
# Create secret
awslocal secretsmanager create-secret \
  --name "lab/database/credentials" \
  --secret-string '{"username":"admin","password":"s3cret"}'

# Retrieve secret
awslocal secretsmanager get-secret-value \
  --secret-id "lab/database/credentials" | jq -r '.SecretString'

# List secrets
awslocal secretsmanager list-secrets
```

### Test IAM

```bash
# Create role
awslocal iam create-role \
  --role-name test-role \
  --assume-role-policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"lambda.amazonaws.com"},"Action":"sts:AssumeRole"}]}'

# List roles
awslocal iam list-roles | jq '.Roles[].RoleName'
```

### Test SQS

```bash
# Create queue
awslocal sqs create-queue --queue-name test-queue

# Send message
awslocal sqs send-message \
  --queue-url http://localhost:4566/000000000000/test-queue \
  --message-body "Hello from LocalStack"

# Receive message
awslocal sqs receive-message \
  --queue-url http://localhost:4566/000000000000/test-queue
```

## Using with Terraform

### Provider Configuration

```hcl
# terraform/environments/local/providers.tf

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
    sqs            = "http://localhost:4566"
    sns            = "http://localhost:4566"
    secretsmanager = "http://localhost:4566"
    lambda         = "http://localhost:4566"
    dynamodb       = "http://localhost:4566"
    cloudwatch     = "http://localhost:4566"
  }
}
```

### Example Terraform Module

```hcl
# terraform/environments/local/main.tf

resource "aws_s3_bucket" "lab" {
  bucket = "lab-artifacts"
}

resource "aws_secretsmanager_secret" "db_creds" {
  name = "lab/database/credentials"
}

resource "aws_secretsmanager_secret_version" "db_creds" {
  secret_id     = aws_secretsmanager_secret.db_creds.id
  secret_string = jsonencode({
    username = "admin"
    password = "s3cret"
  })
}
```

### Run Terraform

```bash
# Using Taskfile
task tf:init
task tf:plan
task tf:apply

# Or manually
cd terraform/environments/local
terraform init
terraform plan
terraform apply -auto-approve
```

## Common Commands

| Command | Description |
|---------|-------------|
| `localstack start -d` | Start in background |
| `localstack stop` | Stop |
| `localstack status` | Check running status |
| `localstack logs` | View logs |
| `localstack logs -f` | Follow logs |
| `localstack wait -t 30` | Wait until ready |
| `localstack auth whoami` | Check auth status |
| `localstack auth set-token` | Set auth token |
| `localstack config show` | Show configuration |

## Troubleshooting

### LocalStack Won't Start

```bash
# Check Docker is running
docker ps

# Check if port 4566 is in use
lsof -i :4566

# Remove old container and retry
docker rm -f localstack-main
localstack start -d
```

### Authentication Failed

```bash
# Verify token is set
echo $LOCALSTACK_AUTH_TOKEN

# Re-authenticate
localstack auth set-token YOUR_TOKEN_HERE
localstack auth whoami
```

### Services Not Available

```bash
# Check health endpoint
curl -s http://localhost:4566/_localstack/health | jq .

# Some services need Pro token
# Free: s3, sqs, sns, iam, lambda, dynamodb
# Pro:  secretsmanager, eks, rds, ecs
```

### Connection Refused

```bash
# Ensure LocalStack is running
localstack status

# Check Docker logs
docker logs localstack-main

# Restart
localstack stop
localstack start -d
localstack wait -t 30
```

### Clean Reset

```bash
# Nuclear option — removes all data
localstack stop
docker rm -f localstack-main
docker volume prune -f
localstack start -d
```
