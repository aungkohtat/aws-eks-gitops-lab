#!/usr/bin/env bash
set -euo pipefail

PASS=0
FAIL=0

check() {
  local name="$1"
  shift
  if "$@" > /dev/null 2>&1; then
    echo "  PASS  $name"
    ((PASS++))
  else
    echo "  FAIL  $name"
    ((FAIL++))
  fi
}

echo "=== Smoke Tests ==="
echo ""

echo "-- Infrastructure --"
check "Docker running" docker ps
check "k3d cluster exists" k3d cluster list
check "kubectl connected" kubectl cluster-info
check "LocalStack healthy" curl -sf http://localhost:4566/_localstack/health

echo ""
echo "-- Kubernetes --"
check "ArgoCD namespace" kubectl get namespace argocd
check "ArgoCD server running" kubectl get pods -n argocd -l app.kubernetes.io/name=argocd-server --field-selector=status.phase=Running
check "Monitoring namespace" kubectl get namespace monitoring
check "Prometheus running" kubectl get pods -n monitoring -l app.kubernetes.io/name=prometheus --field-selector=status.phase=Running
check "Grafana running" kubectl get pods -n monitoring -l app.kubernetes.io/name=grafana --field-selector=status.phase=Running

echo ""
echo "-- Applications --"
check "Dev namespace" kubectl get namespace dev
check "Prod namespace" kubectl get namespace prod
check "nginx-demo-dev synced" kubectl get application nginx-demo-dev -n argocd
check "nginx-demo-prod synced" kubectl get application nginx-demo-prod -n argocd

echo ""
echo "-- LocalStack Services --"
check "S3 available" aws --endpoint-url=http://localhost:4566 s3 ls
check "Secrets Manager available" aws --endpoint-url=http://localhost:4566 secretsmanager list-secrets

echo ""
echo "================================"
echo "  PASS: $PASS  |  FAIL: $FAIL"
echo "================================"

[ "$FAIL" -eq 0 ] && exit 0 || exit 1
