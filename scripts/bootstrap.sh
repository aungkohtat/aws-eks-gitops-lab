#!/usr/bin/env bash
set -euo pipefail

echo "=== aws-eks-gitops-lab bootstrap ==="
echo ""

# Check required tools
REQUIRED_TOOLS=(colima docker k3d kubectl helm kustomize terraform argocd localstack task jq yq)
MISSING=()

for tool in "${REQUIRED_TOOLS[@]}"; do
  if ! command -v "$tool" &>/dev/null; then
    MISSING+=("$tool")
  fi
done

if [ ${#MISSING[@]} -gt 0 ]; then
  echo "Missing tools: ${MISSING[*]}"
  echo ""
  echo "Install with:"
  echo "  brew install colima docker docker-compose"
  echo "  brew install k3d kubectl k9s helm kustomize"
  echo "  brew install terraform argocd"
  echo "  brew install localstack/tap/localstack-cli"
  echo "  brew install go-task/tap/go-task"
  echo "  brew install jq yq"
  exit 1
fi

echo "All tools installed."
echo ""

# Set up direnv
if [ ! -f .envrc ]; then
  echo "Creating .envrc..."
  cat > .envrc << 'EOF'
export LOCALSTACK_AUTH_TOKEN=$(security find-generic-password -s "localstack-auth-token" -w 2>/dev/null || echo "")
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION=us-east-1
export AWS_ENDPOINT_URL=http://localhost:4566
EOF
  echo "Run 'direnv allow' to activate."
else
  echo ".envrc already exists."
fi

echo ""
echo "Bootstrap complete. Run 'task up' to start the lab."
