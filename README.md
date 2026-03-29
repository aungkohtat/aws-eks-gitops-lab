<div align="center">

# aws-eks-gitops-lab

**A local-to-cloud EKS simulation lab for practicing GitOps workflows with ArgoCD, Terraform, and Kubernetes**

[![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)](https://www.terraform.io/)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-326CE5?style=for-the-badge&logo=kubernetes&logoColor=white)](https://kubernetes.io/)
[![ArgoCD](https://img.shields.io/badge/ArgoCD-EF7B4D?style=for-the-badge&logo=argo&logoColor=white)](https://argoproj.github.io/cd/)
[![AWS](https://img.shields.io/badge/AWS-232F3E?style=for-the-badge&logo=amazonwebservices&logoColor=white)](https://aws.amazon.com/)
[![Docker](https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white)](https://www.docker.com/)
[![Kustomize](https://img.shields.io/badge/Kustomize-326CE5?style=for-the-badge&logo=kubernetes&logoColor=white)](https://kustomize.io/)
[![LocalStack](https://img.shields.io/badge/LocalStack-4728B2?style=for-the-badge&logo=localstack&logoColor=white)](https://localstack.cloud/)

---

*Simulate a production-grade AWS EKS environment entirely on your local machine using open-source tools.*

</div>

## Overview

This project provides a fully local simulation of an AWS EKS-based GitOps deployment pipeline. It bridges the gap between local development and cloud infrastructure by emulating AWS services with **LocalStack**, running Kubernetes via **k3d**, and managing deployments through **ArgoCD** with **Kustomize** overlays.

### Why This Lab?

- Practice Terraform against emulated AWS without cloud costs
- Test Kustomize overlays and ArgoCD sync policies locally
- Validate Kubernetes manifests before pushing to real EKS
- Learn GitOps workflows in a safe, reproducible environment

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        LOCAL MACHINE (Colima)                   │
│                                                                 │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────────┐  │
│  │  LocalStack   │    │   Terraform   │    │    Git Repo      │  │
│  │              │    │              │    │   (GitHub)        │  │
│  │  S3, IAM,    │◄───│  Modules     │    │                  │  │
│  │  SecretsManager│   │  Plans       │    │  apps/           │  │
│  │  SQS, SNS    │    │  State       │    │  manifests/      │  │
│  └──────┬───────┘    └──────────────┘    └────────┬─────────┘  │
│         │                                          │            │
│         │            ┌─────────────────────────────┘            │
│         │            │                                          │
│  ┌──────▼────────────▼──────────────────────────────────────┐  │
│  │                    k3d Cluster                             │  │
│  │                                                           │  │
│  │  ┌─────────┐  ┌──────────┐  ┌─────────┐  ┌───────────┐  │  │
│  │  │ ArgoCD  │  │Kustomize │  │Secrets  │  │Prometheus │  │  │
│  │  │         │──│ Overlays │  │CSI      │  │+ Grafana  │  │  │
│  │  │ Server  │  │ dev/prod │  │Driver   │  │+ Loki     │  │  │
│  │  └─────────┘  └──────────┘  └─────────┘  └───────────┘  │  │
│  │                                                           │  │
│  │  ┌─────────────────────────────────────────────────────┐  │  │
│  │  │              Application Workloads                   │  │  │
│  │  │  nginx-demo  │  sample-api  │  microservices        │  │  │
│  │  └─────────────────────────────────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────────┘  │
│                                                                 │
│  ┌──────────────────────────────────────────────────────────┐  │
│  │  Taskfile.yml — Orchestrates all lifecycle commands       │  │
│  │  task up | task deploy | task monitor | task down         │  │
│  └──────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

> **TODO:** Replace with a rendered architecture diagram (draw.io / Excalidraw)

## Tech Stack

| Layer | Tool | Purpose |
|-------|------|---------|
| Container Runtime | **Colima** | Open-source Docker Desktop replacement |
| Kubernetes | **k3d** | Lightweight K3s clusters in Docker |
| Infrastructure | **Terraform** | Provision AWS resources via LocalStack |
| AWS Emulation | **LocalStack** | S3, IAM, Secrets Manager, SQS, SNS |
| GitOps | **ArgoCD** | Declarative continuous delivery |
| Config Management | **Kustomize** | Environment-specific overlays |
| Secrets | **CSI Driver** | Mount AWS Secrets Manager into pods |
| Monitoring | **Prometheus + Grafana + Loki** | Metrics, dashboards, logs |
| Orchestration | **Taskfile** | Single-command lab lifecycle |

## Prerequisites

### System Requirements

See [requirements.md](requirements.md) for detailed specs.

### Install Dependencies

```bash
# Container runtime
brew install colima docker docker-compose

# Kubernetes
brew install k3d kubectl k9s helm kustomize

# Infrastructure
brew install terraform tflint terraform-docs tfsec checkov

# AWS
brew install awscli localstack/tap/localstack-cli

# GitOps
brew install argocd

# Monitoring & debugging
brew install stern lazydocker

# Orchestration
brew install go-task/tap/go-task

# Utilities
brew install jq yq
```

### Verify Installation

```bash
task doctor
```

## Getting Started

### 1. Clone the Repository

```bash
git clone git@github.com:aungkohtat/aws-eks-gitops-lab.git
cd aws-eks-gitops-lab
```

### 2. Start the Lab

```bash
# Start everything (Colima + k3d + LocalStack + ArgoCD + Monitoring)
task up
```

### 3. Deploy Applications

```bash
# Deploy sample apps via ArgoCD
task deploy

# Check ArgoCD UI
task argocd:ui
# Open: https://localhost:9090

# Check Grafana
task grafana:ui
# Open: http://localhost:3000
```

### 4. Provision AWS Resources (LocalStack)

```bash
# Initialize and apply Terraform against LocalStack
task tf:init
task tf:plan
task tf:apply
```

### 5. Explore

```bash
# Open k9s dashboard
task k9s

# View ArgoCD app status
task argocd:status

# Tail logs across all pods
task logs
```

### 6. Tear Down

```bash
# Stop everything
task down
```

## Available Tasks

| Command | Description |
|---------|-------------|
| `task up` | Start full lab environment |
| `task down` | Stop and clean up everything |
| `task status` | Show status of all components |
| `task doctor` | Verify all prerequisites installed |
| `task deploy` | Deploy apps via ArgoCD |
| `task tf:init` | Initialize Terraform |
| `task tf:plan` | Plan Terraform changes |
| `task tf:apply` | Apply Terraform to LocalStack |
| `task tf:destroy` | Destroy Terraform resources |
| `task argocd:ui` | Port-forward ArgoCD UI |
| `task argocd:status` | Show ArgoCD app sync status |
| `task grafana:ui` | Port-forward Grafana UI |
| `task k9s` | Launch k9s cluster explorer |
| `task logs` | Tail all pod logs via stern |
| `task test` | Run integration tests |
| `task reset` | Full reset (delete cluster + volumes) |

## Key Features

### AWS Secrets Manager Integration via CSI Driver

Mount secrets from LocalStack's Secrets Manager directly into pods using the Kubernetes Secrets Store CSI Driver:

```yaml
# SecretProviderClass example
apiVersion: secrets-store.csi.x-k8s.io/v1
kind: SecretProviderClass
metadata:
  name: aws-secrets
spec:
  provider: aws
  parameters:
    objects: |
      - objectName: "lab/database/credentials"
        objectType: "secretsmanager"
```

This mirrors the production pattern used with real EKS + AWS Secrets Manager, enabling you to:

- Test secret rotation workflows locally
- Validate CSI Driver configurations before deploying to cloud
- Practice zero-secret-in-git policies

### Multi-Environment Overlays (Kustomize)

```
apps/
├── base/                  # Shared manifests
│   ├── deployment.yaml
│   ├── service.yaml
│   └── kustomization.yaml
├── overlays/
│   ├── dev/               # Dev-specific patches
│   │   ├── kustomization.yaml
│   │   └── replicas-patch.yaml
│   └── prod/              # Prod-like settings
│       ├── kustomization.yaml
│       └── resources-patch.yaml
```

### GitOps with ArgoCD App-of-Apps

```
argocd/
├── app-of-apps.yaml       # Root application
├── apps/
│   ├── nginx-demo.yaml
│   ├── monitoring.yaml
│   └── secrets-store.yaml
```

### Local Terraform with LocalStack

```
terraform/
├── modules/
│   ├── s3/
│   ├── iam/
│   └── secrets-manager/
├── environments/
│   └── local/
│       ├── main.tf
│       ├── providers.tf   # LocalStack endpoints
│       └── terraform.tfvars
```

## Project Structure

```
aws-eks-gitops-lab/
├── Taskfile.yml              # Lab orchestration
├── README.md
├── requirements.md
├── apps/                     # Application manifests
│   ├── base/
│   └── overlays/
│       ├── dev/
│       └── prod/
├── argocd/                   # ArgoCD application definitions
│   ├── app-of-apps.yaml
│   └── apps/
├── terraform/                # Infrastructure as Code
│   ├── modules/
│   └── environments/
│       └── local/
├── monitoring/               # Prometheus + Grafana + Loki
│   ├── dashboards/
│   └── alerts/
├── scripts/                  # Helper scripts
│   ├── bootstrap.sh
│   └── seed-secrets.sh
├── tests/                    # Integration tests
│   └── smoke-test.sh
└── docs/                     # Additional documentation
    └── architecture.excalidraw
```

## Learning Path

| Phase | Focus | Tasks |
|-------|-------|-------|
| 1 | Cluster + basics | `task up`, deploy nginx, explore with k9s |
| 2 | GitOps | Configure ArgoCD, push changes, watch sync |
| 3 | Kustomize | Create overlays, test dev vs prod configs |
| 4 | Terraform | Provision S3, IAM, Secrets via LocalStack |
| 5 | Secrets | CSI Driver + Secrets Manager integration |
| 6 | Monitoring | Prometheus rules, Grafana dashboards, Loki |
| 7 | Full pipeline | End-to-end: git push to running workload |

## Contributing

This is a personal learning lab. Feel free to fork and adapt for your own use.

## License

MIT
