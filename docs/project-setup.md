# Project Setup Guide

Complete step-by-step guide to set up and run the aws-eks-gitops-lab on macOS.

## Table of Contents

- [1. Install Tools](#1-install-tools)
- [2. Configure Docker Runtime (Colima)](#2-configure-docker-runtime-colima)
- [3. Create Kubernetes Cluster (k3d)](#3-create-kubernetes-cluster-k3d)
- [4. Install ArgoCD](#4-install-argocd)
- [5. Install Monitoring Stack](#5-install-monitoring-stack)
- [6. Start LocalStack](#6-start-localstack)
- [7. Deploy Terraform Modules](#7-deploy-terraform-modules)
- [8. Deploy Applications via ArgoCD](#8-deploy-applications-via-argocd)
- [9. Verify Everything](#9-verify-everything)
- [Quick Start (TL;DR)](#quick-start-tldr)
- [Daily Workflow](#daily-workflow)
- [Stopping the Lab](#stopping-the-lab)

---

## 1. Install Tools

### Required Tools

```bash
# Container runtime (open source Docker Desktop replacement)
brew install colima docker docker-compose

# Kubernetes tools
brew install k3d kubectl k9s helm kustomize

# Infrastructure as Code
brew install terraform tflint terraform-docs tfsec checkov

# AWS tools
brew install awscli localstack/tap/localstack-cli

# GitOps
brew install argocd

# Monitoring & debugging
brew install stern lazydocker

# Task runner
brew install go-task/tap/go-task

# Utilities
brew install jq yq direnv
```

### Verify All Tools

```bash
task doctor
```

Expected output — all tools should show a checkmark:

```
Checking required tools...

  ✓ colima
  ✓ docker
  ✓ docker-compose
  ✓ k3d
  ✓ kubectl
  ✓ helm
  ✓ kustomize
  ✓ terraform
  ✓ argocd
  ✓ localstack
  ✓ aws-cli
  ✓ k9s
  ✓ stern
  ✓ jq
  ✓ yq

Done.
```

### Optional: Install awslocal

Wrapper that auto-routes AWS CLI commands to LocalStack:

```bash
pip install awscli-local
```

---

## 2. Configure Docker Runtime (Colima)

Colima is a free, open-source container runtime for macOS. It replaces Docker Desktop.

### Important: Stop Docker Desktop First

If Docker Desktop is running, stop it to avoid port conflicts:

```bash
# Quit Docker Desktop from the menu bar, or:
osascript -e 'quit app "Docker Desktop"'
```

### Start Colima

```bash
# Start with recommended resources
colima start --cpu 4 --memory 8 --disk 60
```

Resource guidelines:

| Your Mac RAM | Allocate to Colima |
|-------------|-------------------|
| 16 GB | `--memory 8` |
| 32 GB | `--memory 12` |
| 64 GB | `--memory 16` |

### Verify Docker Works

```bash
docker ps
docker info | grep "Operating System"
```

You should see `Alpine Linux` (Colima's VM), not `Docker Desktop`.

### Using Taskfile

```bash
task colima:start    # Start
task colima:stop     # Stop
```

### Colima Tips

```bash
# Check status
colima status

# SSH into the VM (for debugging)
colima ssh

# Stop when done for the day
colima stop

# Start again (remembers settings)
colima start
```

---

## 3. Create Kubernetes Cluster (k3d)

k3d runs lightweight Kubernetes (k3s) inside Docker containers.

### Create the Lab Cluster

```bash
task cluster:create
```

This runs:

```bash
k3d cluster create ms-lab \
  --servers 1 \
  --agents 2 \
  -p "8080:80@loadbalancer" \
  -p "8443:443@loadbalancer" \
  --k3s-arg "--disable=traefik@server:0" \
  --wait
```

What this creates:

| Component | Count | Purpose |
|-----------|-------|---------|
| Server node | 1 | Control plane |
| Agent nodes | 2 | Worker nodes |
| Load balancer | 1 | Exposes ports 8080/8443 |

### Verify the Cluster

```bash
kubectl cluster-info
kubectl get nodes
```

Expected output:

```
NAME                   STATUS   ROLES                  AGE
k3d-ms-lab-server-0    Ready    control-plane,master   1m
k3d-ms-lab-agent-0     Ready    <none>                 1m
k3d-ms-lab-agent-1     Ready    <none>                 1m
```

### Explore with k9s

```bash
task k9s
```

Key shortcuts inside k9s:

| Key | Action |
|-----|--------|
| `:pods` | View all pods |
| `:svc` | View services |
| `:deploy` | View deployments |
| `:ns` | Switch namespace |
| `/` | Search/filter |
| `d` | Describe resource |
| `l` | View logs |
| `Ctrl+C` | Quit |

### Cluster Management

```bash
task cluster:stop     # Stop without deleting
task cluster:start    # Start again
task cluster:delete   # Delete completely
```

---

## 4. Install ArgoCD

ArgoCD is the GitOps continuous delivery tool that syncs your Git repo to the cluster.

### Install via Taskfile

```bash
task argocd:install
```

This installs ArgoCD using Helm into the `argocd` namespace.

### Get the Admin Password

```bash
task argocd:password
```

Save this password — you'll need it for the UI.

### Access the ArgoCD UI

```bash
task argocd:ui
```

Then open: **https://localhost:9090**

Login credentials:

| Field | Value |
|-------|-------|
| Username | `admin` |
| Password | output of `task argocd:password` |

> Note: The browser will show a certificate warning. Click "Advanced" > "Proceed" — this is expected for local self-signed certs.

### Verify ArgoCD Pods

```bash
kubectl get pods -n argocd
```

Expected — all pods should be `Running`:

```
argocd-application-controller-0     1/1     Running
argocd-dex-server-xxx               1/1     Running
argocd-redis-xxx                    1/1     Running
argocd-repo-server-xxx              1/1     Running
argocd-server-xxx                   1/1     Running
```

---

## 5. Install Monitoring Stack

The monitoring stack includes Prometheus (metrics), Grafana (dashboards), and Loki (logs).

### Install via Taskfile

```bash
task monitoring:install
```

This installs:
- **kube-prometheus-stack** (Prometheus + Grafana + Alertmanager)
- **Loki + Promtail** (log aggregation)

### Access Grafana

```bash
task grafana:ui
```

Then open: **http://localhost:3000**

| Field | Value |
|-------|-------|
| Username | `admin` |
| Password | `admin` |

### Access Prometheus

```bash
task prometheus:ui
```

Then open: **http://localhost:9091**

### Verify Monitoring Pods

```bash
kubectl get pods -n monitoring
```

Expected — multiple pods should be `Running`:

```
alertmanager-monitoring-xxx                  2/2     Running
monitoring-grafana-xxx                       3/3     Running
monitoring-kube-prometheus-operator-xxx      1/1     Running
monitoring-kube-state-metrics-xxx            1/1     Running
monitoring-prometheus-node-exporter-xxx      1/1     Running
prometheus-monitoring-kube-prometheus-xxx     2/2     Running
loki-0                                       1/1     Running
loki-promtail-xxx                            1/1     Running
```

### Import Custom Dashboard

1. Open Grafana (http://localhost:3000)
2. Go to **Dashboards** > **Import**
3. Upload `monitoring/dashboards/nginx-demo.json`
4. Select **Prometheus** as the data source

---

## 6. Start LocalStack

LocalStack emulates AWS services locally. See [localstack-setup.md](localstack-setup.md) for detailed auth setup.

### Authentication (First Time Only)

Store your token securely in macOS Keychain:

```bash
security add-generic-password -a "$USER" -s "localstack-auth-token" -w "YOUR_TOKEN_HERE"
```

### Set Up direnv (First Time Only)

```bash
# Run the bootstrap script
./scripts/bootstrap.sh

# Allow direnv to load the .envrc
direnv allow
```

### Start LocalStack

```bash
task localstack:start
```

### Verify

```bash
task localstack:health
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

---

## 7. Deploy Terraform Modules

Terraform provisions AWS resources (S3, IAM, Secrets Manager) against LocalStack.

### Initialize

```bash
task tf:init
```

### Preview Changes

```bash
task tf:plan
```

Expected output shows 3 modules being created:

```
Plan: 8 to add, 0 to change, 0 to destroy.
```

### Apply

```bash
task tf:apply
```

### Verify Resources

```bash
# S3 bucket
aws --endpoint-url=http://localhost:4566 s3 ls

# Secrets
aws --endpoint-url=http://localhost:4566 secretsmanager list-secrets | jq '.SecretList[].Name'

# IAM role
aws --endpoint-url=http://localhost:4566 iam list-roles | jq '.Roles[].RoleName'
```

### Other Terraform Commands

```bash
task tf:fmt         # Format code
task tf:validate    # Validate config
task tf:scan        # Security scan (tfsec + checkov)
task tf:destroy     # Tear down resources
```

---

## 8. Deploy Applications via ArgoCD

### Deploy All Apps (App-of-Apps)

```bash
task deploy
```

This applies the `argocd/app-of-apps.yaml` which automatically deploys:

| Application | Namespace | Source |
|------------|-----------|--------|
| nginx-demo-dev | dev | `apps/overlays/dev/` |
| nginx-demo-prod | prod | `apps/overlays/prod/` |
| monitoring | monitoring | Helm chart |

### Verify in ArgoCD UI

Open https://localhost:9090 and check that all apps show **Synced** and **Healthy**.

### Verify Pods

```bash
# Dev environment (1 replica)
kubectl get pods -n dev

# Prod environment (3 replicas)
kubectl get pods -n prod
```

### Deploy a Single App

```bash
task deploy:app -- nginx-demo-dev
```

### Check ArgoCD Status (CLI)

```bash
task argocd:status
```

### Test GitOps Flow

1. Edit `apps/overlays/dev/replicas-patch.yaml` — change replicas to `2`
2. Commit and push
3. Watch ArgoCD auto-sync (or manually sync in UI)
4. Verify: `kubectl get pods -n dev` shows 2 pods

---

## 9. Verify Everything

### Run Smoke Tests

```bash
./tests/smoke-test.sh
```

Expected output:

```
=== Smoke Tests ===

-- Infrastructure --
  PASS  Docker running
  PASS  k3d cluster exists
  PASS  kubectl connected
  PASS  LocalStack healthy

-- Kubernetes --
  PASS  ArgoCD namespace
  PASS  ArgoCD server running
  PASS  Monitoring namespace
  PASS  Prometheus running
  PASS  Grafana running

-- Applications --
  PASS  Dev namespace
  PASS  Prod namespace
  PASS  nginx-demo-dev synced
  PASS  nginx-demo-prod synced

-- LocalStack Services --
  PASS  S3 available
  PASS  Secrets Manager available

================================
  PASS: 15  |  FAIL: 0
================================
```

### Or Use Taskfile

```bash
task test
```

### Check Full Status

```bash
task status
```

---

## Quick Start (TL;DR)

If all tools are already installed:

```bash
cd ~/repos/aws-eks-gitops-lab

# Start everything
task up

# Deploy Terraform resources
task tf:init && task tf:apply

# Deploy apps via ArgoCD
task deploy

# Verify
task test

# Access UIs
task argocd:ui       # https://localhost:9090
task grafana:ui      # http://localhost:3000
task k9s             # Terminal UI
```

---

## Daily Workflow

### Morning — Start Lab

```bash
cd ~/repos/aws-eks-gitops-lab
task up
```

### During Work

```bash
# Explore cluster
task k9s

# Check app status
task argocd:status

# Tail logs
task logs

# Tail logs for specific namespace
task logs:ns -- dev

# View containers
task lazydocker
```

### Make Changes (GitOps)

```bash
# Edit manifests in apps/ or terraform/
vim apps/overlays/dev/replicas-patch.yaml

# Commit and push
git add -A && git commit -m "feat: scale dev to 3 replicas" && git push

# ArgoCD auto-syncs, or manually:
task argocd:status
```

### End of Day — Stop Lab

```bash
task down
```

---

## Stopping the Lab

### Pause (Keep Data)

```bash
task cluster:stop      # Stop K8s cluster
task localstack:stop   # Stop LocalStack
task colima:stop       # Stop container runtime
```

### Resume

```bash
task colima:start      # Start runtime
task cluster:start     # Start cluster (all apps still there)
task localstack:start  # Start LocalStack
```

### Full Teardown

```bash
task down              # Stop cluster + LocalStack + Colima
```

### Nuclear Reset

```bash
task reset             # Destroys everything and starts fresh
```

---

## Access Points Summary

| Service | URL | Credentials |
|---------|-----|-------------|
| ArgoCD | https://localhost:9090 | admin / `task argocd:password` |
| Grafana | http://localhost:3000 | admin / admin |
| Prometheus | http://localhost:9091 | - |
| LocalStack | http://localhost:4566 | - |
| k3d LB (HTTP) | http://localhost:8080 | - |
| k3d LB (HTTPS) | https://localhost:8443 | - |

## Taskfile Commands Reference

| Command | Description |
|---------|-------------|
| **Lifecycle** | |
| `task up` | Start full lab |
| `task down` | Stop everything |
| `task status` | Show all component status |
| `task doctor` | Check prerequisites |
| `task reset` | Nuclear reset |
| `task test` | Run smoke tests |
| **Cluster** | |
| `task cluster:create` | Create k3d cluster |
| `task cluster:delete` | Delete cluster |
| `task cluster:start` | Start stopped cluster |
| `task cluster:stop` | Stop without deleting |
| **ArgoCD** | |
| `task argocd:install` | Install ArgoCD |
| `task argocd:ui` | Open UI (port-forward) |
| `task argocd:password` | Get admin password |
| `task argocd:status` | Show app sync status |
| **Monitoring** | |
| `task monitoring:install` | Install Prometheus + Grafana + Loki |
| `task grafana:ui` | Open Grafana |
| `task prometheus:ui` | Open Prometheus |
| **Terraform** | |
| `task tf:init` | Initialize |
| `task tf:plan` | Preview changes |
| `task tf:apply` | Apply to LocalStack |
| `task tf:destroy` | Destroy resources |
| `task tf:fmt` | Format code |
| `task tf:validate` | Validate config |
| `task tf:scan` | Security scan |
| **Deploy** | |
| `task deploy` | Deploy all apps (app-of-apps) |
| `task deploy:app -- name` | Deploy single app |
| **Tools** | |
| `task k9s` | K8s TUI explorer |
| `task logs` | Tail all pod logs |
| `task logs:ns -- ns` | Tail namespace logs |
| `task lazydocker` | Docker TUI |
| **Colima** | |
| `task colima:start` | Start runtime |
| `task colima:stop` | Stop runtime |
| **LocalStack** | |
| `task localstack:start` | Start AWS emulator |
| `task localstack:stop` | Stop |
| `task localstack:health` | Check health |
