#!/usr/bin/env bash
set -euo pipefail

ENDPOINT="http://localhost:4566"

echo "=== Seeding LocalStack Secrets ==="
echo ""

# Check LocalStack is running
if ! curl -sf "$ENDPOINT/_localstack/health" > /dev/null 2>&1; then
  echo "ERROR: LocalStack is not running. Start it with 'task localstack:start'"
  exit 1
fi

# Database credentials
echo "Creating lab/database/credentials..."
aws --endpoint-url="$ENDPOINT" secretsmanager create-secret \
  --name "lab/database/credentials" \
  --secret-string '{"username":"admin","password":"s3cret","host":"localhost","port":5432}' \
  2>/dev/null || \
aws --endpoint-url="$ENDPOINT" secretsmanager update-secret \
  --secret-id "lab/database/credentials" \
  --secret-string '{"username":"admin","password":"s3cret","host":"localhost","port":5432}'

# API key
echo "Creating lab/app/api-key..."
aws --endpoint-url="$ENDPOINT" secretsmanager create-secret \
  --name "lab/app/api-key" \
  --secret-string '{"key":"local-test-api-key-12345"}' \
  2>/dev/null || \
aws --endpoint-url="$ENDPOINT" secretsmanager update-secret \
  --secret-id "lab/app/api-key" \
  --secret-string '{"key":"local-test-api-key-12345"}'

echo ""
echo "Secrets seeded. Verify with:"
echo "  aws --endpoint-url=$ENDPOINT secretsmanager list-secrets | jq '.SecretList[].Name'"
