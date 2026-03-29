# ArgoCD Private Repository Setup

How to connect ArgoCD to a private GitHub repository and deploy applications via GitOps.

## Table of Contents

- [Overview](#overview)
- [Create GitHub Personal Access Token](#create-github-personal-access-token)
- [Store Token Securely](#store-token-securely)
- [Login to ArgoCD CLI](#login-to-argocd-cli)
- [Add Private Repo to ArgoCD](#add-private-repo-to-argocd)
- [Deploy Applications](#deploy-applications)
- [Verify in ArgoCD UI](#verify-in-argocd-ui)
- [Alternative: Add Repo via ArgoCD UI](#alternative-add-repo-via-argocd-ui)
- [Alternative: Use SSH Key](#alternative-use-ssh-key)
- [Managing Repos](#managing-repos)
- [Token Rotation](#token-rotation)
- [Troubleshooting](#troubleshooting)

---

## Overview

ArgoCD needs credentials to access private GitHub repositories. This guide covers creating a GitHub token, storing it securely in macOS Keychain, and connecting it to ArgoCD.

```
GitHub (Private Repo)
        │
        │  HTTPS + PAT token
        ▼
ArgoCD Repo Server
        │
        │  Watches for changes
        ▼
ArgoCD Application Controller
        │
        │  Syncs manifests
        ▼
Kubernetes Cluster
```

---

## Create GitHub Personal Access Token

### Option A: Classic Token (Recommended — Simpler)

1. Open GitHub token creation page:

```bash
open "https://github.com/settings/tokens/new"
```

2. Fill in:

| Field | Value |
|-------|-------|
| Note | `argocd-lab` |
| Expiration | 90 days |
| Scopes | **repo** (check the entire box) |

3. Click **Generate token**
4. **Copy the token immediately** — you won't see it again

### Option B: Fine-Grained Token

1. Open:

```bash
open "https://github.com/settings/personal-access-tokens/new"
```

2. Fill in:

| Field | Value |
|-------|-------|
| Token name | `argocd-lab` |
| Expiration | 90 days |
| Repository access | **Only select repositories** > `aws-eks-gitops-lab` |

3. Set permissions:

| Permission | Access Level |
|-----------|-------------|
| **Contents** | **Read and write** |
| **Metadata** | **Read-only** |

> **Important:** Contents must be **Read and write**, not Read-only. ArgoCD uses `git ls-remote` which requires write-level access with fine-grained tokens.

4. Click **Generate token**
5. **Copy the token immediately**

### Which Token Type to Use?

| | Classic Token | Fine-Grained Token |
|--|--------------|-------------------|
| Setup | Simpler | More steps |
| Scope | All repos (with `repo` scope) | Per-repository |
| Security | Broader access | Least privilege |
| Compatibility | Works everywhere | Some quirks (write needed for read ops) |

**For a personal lab:** Classic token is fine.
**For production/team use:** Fine-grained token with minimal permissions.

---

## Store Token Securely

Store the token in macOS Keychain (encrypted, not in plaintext files):

### Add Token

```bash
security add-generic-password -a "$USER" -s "github-argocd-token" -w "ghp_YOUR_TOKEN_HERE"
```

### Verify It's Stored

```bash
security find-generic-password -s "github-argocd-token" -w
```

Should print your token.

### Why Keychain?

- Encrypted at rest by macOS
- No plaintext files with tokens
- Easy to retrieve in scripts
- Same approach used for LocalStack token

---

## Login to ArgoCD CLI

### Prerequisites

ArgoCD must be running and port-forwarded:

```bash
# In a separate terminal
task argocd:ui
```

Or:

```bash
kubectl port-forward svc/argocd-server -n argocd 9090:443 &
```

### Get Admin Password

```bash
task argocd:password
```

Or:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 -d && echo
```

### Login

```bash
argocd login localhost:9090 \
  --insecure \
  --username admin \
  --password $(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)
```

Expected output:

```
'admin:login' logged in successfully
Context 'localhost:9090' updated
```

---

## Add Private Repo to ArgoCD

### Add via CLI

```bash
argocd repo add https://github.com/aungkohtat/aws-eks-gitops-lab.git \
  --username aungkohtat \
  --password $(security find-generic-password -s "github-argocd-token" -w)
```

Expected output:

```
Repository 'https://github.com/aungkohtat/aws-eks-gitops-lab.git' added
```

### Verify Connection

```bash
argocd repo list
```

Expected:

```
TYPE  NAME  REPO                                                          STATUS
git         https://github.com/aungkohtat/aws-eks-gitops-lab.git         Successful
```

If STATUS shows `Successful`, ArgoCD can access the repo.

---

## Deploy Applications

### Deploy App-of-Apps

```bash
kubectl apply -f argocd/app-of-apps.yaml
```

Or:

```bash
task deploy
```

### Watch Sync Progress

```bash
kubectl get applications -n argocd -w
```

Expected (after ~1-2 minutes):

```
NAME              SYNC STATUS   HEALTH STATUS
app-of-apps       Synced        Healthy
nginx-demo-dev    Synced        Healthy
nginx-demo-prod   Synced        Healthy
monitoring        Synced        Healthy
```

### Check Pods Were Created

```bash
# Dev namespace (1 replica)
kubectl get pods -n dev

# Prod namespace (3 replicas)
kubectl get pods -n prod
```

---

## Verify in ArgoCD UI

### Access the UI

```bash
task argocd:ui
```

Open: **https://localhost:9090**

Login: `admin` / password from `task argocd:password`

### What You Should See

The UI shows a tile view of all applications:

```
┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐
│   app-of-apps   │  │ nginx-demo-dev  │  │ nginx-demo-prod │
│                 │  │                 │  │                 │
│  ✓ Synced       │  │  ✓ Synced       │  │  ✓ Synced       │
│  ♥ Healthy      │  │  ♥ Healthy      │  │  ♥ Healthy      │
└─────────────────┘  └─────────────────┘  └─────────────────┘
```

### Click an App to See Details

Clicking `nginx-demo-dev` shows the resource tree:

```
Application: nginx-demo-dev
└── Namespace: dev
    ├── Deployment/nginx-demo
    │   └── ReplicaSet/nginx-demo-xxx
    │       └── Pod/nginx-demo-xxx-yyy
    └── Service/nginx-demo
```

### UI Navigation

| Section | What It Shows |
|---------|--------------|
| **Applications** | All apps with sync/health status |
| **Settings > Repositories** | Connected repos |
| **Settings > Clusters** | Target clusters |
| **User Info** | Current user and token |

---

## Alternative: Add Repo via ArgoCD UI

1. Open https://localhost:9090
2. Click **Settings** (gear icon in left sidebar)
3. Click **Repositories**
4. Click **+ Connect Repo**
5. Fill in:

| Field | Value |
|-------|-------|
| Choose your connection method | VIA HTTPS |
| Type | git |
| Project | default |
| Repository URL | `https://github.com/aungkohtat/aws-eks-gitops-lab.git` |
| Username | `aungkohtat` |
| Password | your PAT token |

6. Click **Connect**
7. Status should show **Successful**

---

## Alternative: Use SSH Key

Instead of HTTPS + token, you can use SSH:

### Generate a Deploy Key

```bash
ssh-keygen -t ed25519 -C "argocd-lab" -f ~/.ssh/argocd-lab -N ""
```

### Add Public Key to GitHub

```bash
# Copy public key
cat ~/.ssh/argocd-lab.pub | pbcopy
```

1. Go to `https://github.com/aungkohtat/aws-eks-gitops-lab/settings/keys`
2. Click **Add deploy key**
3. Title: `argocd-lab`
4. Paste the public key
5. Check **Allow write access** (not strictly needed, but avoids issues)
6. Click **Add key**

### Add to ArgoCD

```bash
argocd repo add git@github.com:aungkohtat/aws-eks-gitops-lab.git \
  --ssh-private-key-path ~/.ssh/argocd-lab
```

### Update app-of-apps.yaml

Change the repoURL to SSH format:

```yaml
spec:
  source:
    repoURL: git@github.com:aungkohtat/aws-eks-gitops-lab.git
```

---

## Managing Repos

### List Connected Repos

```bash
argocd repo list
```

### Remove a Repo

```bash
argocd repo rm https://github.com/aungkohtat/aws-eks-gitops-lab.git
```

### Check Repo Details

```bash
argocd repo get https://github.com/aungkohtat/aws-eks-gitops-lab.git
```

### List via kubectl

```bash
kubectl get secrets -n argocd -l argocd.argoproj.io/secret-type=repository
```

---

## Token Rotation

When your token expires, update it:

### Step 1: Generate New Token on GitHub

Follow the same steps in [Create GitHub Personal Access Token](#create-github-personal-access-token).

### Step 2: Update Keychain

```bash
security delete-generic-password -s "github-argocd-token"
security add-generic-password -a "$USER" -s "github-argocd-token" -w "NEW_TOKEN_HERE"
```

### Step 3: Update in ArgoCD

```bash
# Remove old repo
argocd repo rm https://github.com/aungkohtat/aws-eks-gitops-lab.git

# Re-add with new token
argocd repo add https://github.com/aungkohtat/aws-eks-gitops-lab.git \
  --username aungkohtat \
  --password $(security find-generic-password -s "github-argocd-token" -w)
```

### Step 4: Verify

```bash
argocd repo list
```

Status should show `Successful`.

---

## Troubleshooting

### Error: `Write access to repository not granted`

**Cause:** Fine-grained token has `Contents: Read-only`.

**Fix:** Regenerate token with `Contents: Read and write`. Or use a Classic token with `repo` scope.

### Error: `repository not found`

**Cause:** Token doesn't have access to the repository.

**Fix:**
- For fine-grained token: ensure the repo is selected under "Repository access"
- For classic token: ensure `repo` scope is checked

### Error: `authentication required`

**Cause:** Token is expired or invalid.

**Fix:**

```bash
# Check token works
curl -H "Authorization: token $(security find-generic-password -s "github-argocd-token" -w)" \
  https://api.github.com/repos/aungkohtat/aws-eks-gitops-lab

# If 401, regenerate token and follow Token Rotation steps
```

### Error: `Unable to connect to repository`

**Cause:** ArgoCD repo-server can't reach GitHub.

**Fix:**

```bash
# Check repo-server pods
kubectl get pods -n argocd -l app.kubernetes.io/name=argocd-repo-server

# Check logs
kubectl logs -n argocd -l app.kubernetes.io/name=argocd-repo-server --tail=20

# Check DNS resolution
kubectl exec -n argocd deploy/argocd-repo-server -- nslookup github.com
```

### Apps Stuck on `Unknown` or `OutOfSync`

```bash
# Force refresh
argocd app get app-of-apps --hard-refresh

# Or sync manually
argocd app sync app-of-apps

# Check app events
kubectl describe application app-of-apps -n argocd | tail -20
```

### Remove Everything and Start Over

```bash
# Delete all apps
kubectl delete applications --all -n argocd

# Remove repo
argocd repo rm https://github.com/aungkohtat/aws-eks-gitops-lab.git

# Re-add repo and re-deploy
argocd repo add https://github.com/aungkohtat/aws-eks-gitops-lab.git \
  --username aungkohtat \
  --password $(security find-generic-password -s "github-argocd-token" -w)

kubectl apply -f argocd/app-of-apps.yaml
```
