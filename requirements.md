# Requirements

## System Specifications

### Minimum

| Resource | Requirement |
|----------|------------|
| **CPU** | 4 cores |
| **RAM** | 16 GB total (8 GB allocated to Colima) |
| **Disk** | 60 GB free space |
| **OS** | macOS 13+ (Apple Silicon or Intel) |

### Recommended

| Resource | Requirement |
|----------|------------|
| **CPU** | 8+ cores (Apple M1 Pro/Max or later) |
| **RAM** | 32 GB total (12 GB allocated to Colima) |
| **Disk** | 100 GB free SSD space |
| **OS** | macOS 14+ (Sonoma) on Apple Silicon |

### Resource Allocation Breakdown

```
Component            CPU    RAM       Disk
─────────────────────────────────────────────
Colima VM            4c     8 GB      60 GB
├── k3d cluster      2c     3 GB      —
│   ├── ArgoCD       —      512 MB    —
│   ├── Monitoring   —      1.5 GB    —
│   └── Workloads    —      1 GB      —
├── LocalStack       1c     1 GB      —
└── Other containers —      512 MB    —
─────────────────────────────────────────────
Host OS reserve      4c     8 GB      —
═════════════════════════════════════════════
Total needed         8c     16 GB     60 GB
```

## CLI Tool Versions

### Required

| Tool | Minimum Version | Install Command |
|------|----------------|-----------------|
| **Colima** | >= 0.8.0 | `brew install colima` |
| **Docker** | >= 27.0.0 | `brew install docker` |
| **Docker Compose** | >= 2.30.0 | `brew install docker-compose` |
| **k3d** | >= 5.7.0 | `brew install k3d` |
| **kubectl** | >= 1.30.0 | `brew install kubernetes-cli` |
| **Helm** | >= 3.16.0 | `brew install helm` |
| **Kustomize** | >= 5.5.0 | `brew install kustomize` |
| **Terraform** | >= 1.9.0 | `brew install terraform` |
| **ArgoCD CLI** | >= 2.13.0 | `brew install argocd` |
| **LocalStack** | >= 4.0.0 | `brew install localstack/tap/localstack-cli` |
| **AWS CLI** | >= 2.22.0 | `brew install awscli` |
| **Taskfile** | >= 3.40.0 | `brew install go-task/tap/go-task` |

### Recommended (Productivity)

| Tool | Version | Install Command | Purpose |
|------|---------|-----------------|---------|
| **k9s** | >= 0.32.0 | `brew install k9s` | K8s TUI explorer |
| **stern** | >= 1.30.0 | `brew install stern` | Multi-pod log tailing |
| **lazydocker** | >= 0.24.0 | `brew install lazydocker` | Docker TUI |
| **tflint** | >= 0.54.0 | `brew install tflint` | Terraform linter |
| **tfsec** | >= 1.28.0 | `brew install tfsec` | Terraform security scanner |
| **checkov** | >= 3.2.0 | `brew install checkov` | IaC policy scanner |
| **terraform-docs** | >= 0.19.0 | `brew install terraform-docs` | Auto-generate TF docs |
| **jq** | >= 1.7 | `brew install jq` | JSON processor |
| **yq** | >= 4.44.0 | `brew install yq` | YAML processor |

## Version Check Script

Run the built-in doctor command to verify all versions:

```bash
task doctor
```

Or manually check each tool:

```bash
colima version
docker --version
docker compose version
k3d version
kubectl version --client --short
helm version --short
kustomize version
terraform version
argocd version --client
localstack --version
aws --version
task --version
```

## Network Requirements

### Ports Used

| Port | Service | Protocol |
|------|---------|----------|
| 4566 | LocalStack | HTTP |
| 8080 | k3d Load Balancer (HTTP) | HTTP |
| 8443 | k3d Load Balancer (HTTPS) | HTTPS |
| 9090 | ArgoCD UI (port-forward) | HTTPS |
| 3000 | Grafana (port-forward) | HTTP |
| 9091 | Prometheus (port-forward) | HTTP |
| 3100 | Loki (port-forward) | HTTP |

Ensure these ports are not in use by other services before starting the lab.

### Firewall

No inbound ports required. All traffic is local (`localhost` / `127.0.0.1`).

## Pre-Flight Checklist

Before running `task up` for the first time:

- [ ] macOS with Homebrew installed
- [ ] All required CLI tools installed (see above)
- [ ] Docker Desktop **stopped** (conflicts with Colima)
- [ ] At least 60 GB free disk space
- [ ] At least 16 GB total RAM
- [ ] Ports 4566, 8080, 8443, 9090, 3000 available
- [ ] GitHub SSH key configured (for ArgoCD repo access)
- [ ] `task doctor` passes all checks

## Colima Configuration

### Start Command

```bash
# Minimum
colima start --cpu 4 --memory 8 --disk 60

# Recommended (if you have 32 GB RAM)
colima start --cpu 6 --memory 12 --disk 100

# With Kubernetes built-in (optional, k3d is preferred)
colima start --cpu 4 --memory 8 --disk 60 --kubernetes
```

### Persistent Profile

```bash
# Create a named profile for the lab
colima start --profile lab --cpu 4 --memory 8 --disk 60

# Start/stop by profile name
colima start --profile lab
colima stop --profile lab
```

## Troubleshooting

### Colima Won't Start

```bash
colima delete
colima start --cpu 4 --memory 8 --disk 60
```

### k3d Cluster Fails to Create

```bash
# Check Docker is running
docker ps

# Clean up orphaned clusters
k3d cluster list
k3d cluster delete ms-lab

# Recreate
k3d cluster create ms-lab --servers 1 --agents 2
```

### LocalStack Services Not Responding

```bash
# Check health
curl http://localhost:4566/_localstack/health | jq

# Restart
localstack stop
localstack start -d
```

### Port Conflicts

```bash
# Find what's using a port
lsof -i :8080
lsof -i :9090

# Kill the process or change the port in Taskfile.yml
```
