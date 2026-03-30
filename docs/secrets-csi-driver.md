# Secrets Store CSI Driver Integration

## Overview

The [Secrets Store CSI Driver](https://secrets-store-csi-driver.sigs.k8s.io/) allows Kubernetes pods to mount secrets from external stores (AWS Secrets Manager, Vault, etc.) as volumes. Secrets are synced as Kubernetes Secrets for use as environment variables.

## Architecture

```
LocalStack (Secrets Manager)
        |
        v
AWS Provider (DaemonSet) <--- SecretProviderClass (config)
        |
        v
CSI Driver (DaemonSet) ---> Volume mount in pod (/mnt/secrets)
        |
        v
Synced K8s Secret (app-secrets-synced) ---> envFrom in pod
```

## Secrets Mapped

| LocalStack Secret | Extracted Key | K8s Secret Key | Mount Path |
|---|---|---|---|
| `lab/database/credentials` | `username` | `DB_USERNAME` | `/mnt/secrets/db-username` |
| `lab/database/credentials` | `password` | `DB_PASSWORD` | `/mnt/secrets/db-password` |
| `lab/database/credentials` | `host` | `DB_HOST` | `/mnt/secrets/db-host` |
| `lab/database/credentials` | `port` | `DB_PORT` | `/mnt/secrets/db-port` |
| `lab/app/api-key` | `key` | `API_KEY` | `/mnt/secrets/api-key` |

## Quick Start

```bash
# 1. Seed secrets in LocalStack
./scripts/seed-secrets.sh

# 2. Install CSI Driver + AWS provider
task secrets-csi:install

# 3. Deploy SecretProviderClass to dev/prod
task secrets-csi:deploy

# 4. Verify
task secrets-csi:status
task secrets-csi:verify
```

## Enabling Secrets in nginx-demo

Apply the secrets volume patch in your overlay:

```yaml
# apps/overlays/dev/kustomization.yaml
patches:
  - path: ../../base/secrets-volume-patch.yaml
```

This adds:
- ServiceAccount `nginx-demo`
- CSI volume mount at `/mnt/secrets`
- Environment variables from synced secret `app-secrets-synced`

## Verifying Inside a Pod

```bash
# Check mounted files
kubectl exec -n dev deploy/nginx-demo -- ls /mnt/secrets

# Check environment variables
kubectl exec -n dev deploy/nginx-demo -- env | grep -E 'DB_|API_'
```

## File Structure

```
secrets-csi/
  base/
    kustomization.yaml
    secretproviderclass.yaml     # Maps AWS secrets -> volume + K8s secret
  overlays/
    dev/kustomization.yaml       # namespace: dev
    prod/kustomization.yaml      # namespace: prod
apps/base/
  serviceaccount.yaml            # Required for CSI driver
  secrets-volume-patch.yaml      # Strategic merge patch for deployment
```
