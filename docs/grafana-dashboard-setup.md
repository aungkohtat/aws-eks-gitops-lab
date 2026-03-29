# Grafana Dashboard Setup Guide

How to install, configure, and load custom dashboards into Grafana on the local k3d cluster.

## Table of Contents

- [Prerequisites](#prerequisites)
- [How Grafana Dashboards Auto-Load](#how-grafana-dashboards-auto-load)
- [Deploy Nginx Demo Dashboard](#deploy-nginx-demo-dashboard)
- [Deploy ArgoCD Dashboard](#deploy-argocd-dashboard)
- [Create Your Own Dashboard](#create-your-own-dashboard)
- [Verify Dashboards](#verify-dashboards)
- [Accessing Grafana](#accessing-grafana)
- [Configuring Data Sources](#configuring-data-sources)
- [Troubleshooting](#troubleshooting)

---

## Prerequisites

Before loading dashboards, ensure these are running:

```bash
# Check cluster
kubectl get nodes

# Check monitoring stack
kubectl get pods -n monitoring

# Check Grafana is running
kubectl get pods -n monitoring -l app.kubernetes.io/name=grafana
```

If monitoring isn't installed yet:

```bash
task monitoring:install
```

---

## How Grafana Dashboards Auto-Load

The kube-prometheus-stack installs Grafana with a **sidecar container** (`grafana-sc-dashboard`) that automatically discovers and loads dashboards.

### How It Works

```
1. You create a ConfigMap with label:  grafana_dashboard: "1"
                │
                ▼
2. Sidecar detects the ConfigMap (watches all namespaces)
                │
                ▼
3. Sidecar reads the JSON from ConfigMap data
                │
                ▼
4. Dashboard appears in Grafana UI within ~30 seconds
```

### Key Rule

Any ConfigMap in any namespace with this label gets auto-loaded:

```yaml
metadata:
  labels:
    grafana_dashboard: "1"
```

No manual upload needed. No Grafana restart needed.

---

## Deploy Nginx Demo Dashboard

### Step 1: Apply the ConfigMap

```bash
kubectl apply -f monitoring/dashboards/nginx-demo-configmap.yaml
```

### Step 2: Verify ConfigMap Exists

```bash
kubectl get configmap grafana-dashboard-nginx-demo -n monitoring
```

Expected:

```
NAME                             DATA   AGE
grafana-dashboard-nginx-demo     1      10s
```

### Step 3: Check Sidecar Picked It Up

```bash
kubectl logs -n monitoring deployment/monitoring-grafana -c grafana-sc-dashboard --tail=5
```

Look for a line like:

```
Added nginx-demo.json to folder /tmp/dashboards
```

### Step 4: View in Grafana

```bash
task grafana:ui
```

Open http://localhost:3000 > **Dashboards** > search **"Nginx Demo"**

### What the Nginx Demo Dashboard Shows

| Panel | Metric | Description |
|-------|--------|-------------|
| Pods Running | `kube_pod_status_phase` | Count of running nginx-demo pods |
| CPU Usage | `container_cpu_usage_seconds_total` | CPU per pod in dev/prod |
| Memory Usage | `container_memory_usage_bytes` | Memory per pod in dev/prod |

> Note: Data will appear after nginx-demo pods are deployed. Run `task deploy` first.

---

## Deploy ArgoCD Dashboard

### Step 1: Enable ArgoCD Metrics

ArgoCD needs a ServiceMonitor so Prometheus can scrape its metrics:

```bash
kubectl apply -f - <<'EOF'
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: argocd-metrics
  namespace: monitoring
  labels:
    release: monitoring
spec:
  namespaceSelector:
    matchNames:
      - argocd
  selector:
    matchLabels:
      app.kubernetes.io/name: argocd-server
  endpoints:
    - port: metrics
      interval: 30s
---
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: argocd-application-controller-metrics
  namespace: monitoring
  labels:
    release: monitoring
spec:
  namespaceSelector:
    matchNames:
      - argocd
  selector:
    matchLabels:
      app.kubernetes.io/name: argocd-application-controller
  endpoints:
    - port: metrics
      interval: 30s
---
apiVersion: monitoring.coreos.com/v1
kind: ServiceMonitor
metadata:
  name: argocd-repo-server-metrics
  namespace: monitoring
  labels:
    release: monitoring
spec:
  namespaceSelector:
    matchNames:
      - argocd
  selector:
    matchLabels:
      app.kubernetes.io/name: argocd-repo-server
  endpoints:
    - port: metrics
      interval: 30s
EOF
```

### Step 2: Apply ArgoCD Dashboard ConfigMap

```bash
kubectl apply -f monitoring/dashboards/argocd-configmap.yaml
```

### Step 3: Verify

```bash
kubectl get configmap grafana-dashboard-argocd -n monitoring
```

Open Grafana > search **"ArgoCD Overview"**

### What the ArgoCD Dashboard Shows

| Panel | Metric | Description |
|-------|--------|-------------|
| Apps Total | `argocd_app_info` | Total ArgoCD applications |
| Healthy Apps | `argocd_app_info{health_status="Healthy"}` | Healthy count |
| Degraded Apps | `argocd_app_info{health_status="Degraded"}` | Degraded count |
| Synced Apps | `argocd_app_info{sync_status="Synced"}` | Synced count |
| OutOfSync Apps | `argocd_app_info{sync_status="OutOfSync"}` | OutOfSync count |
| Health Pie Chart | `argocd_app_info` by health_status | Health distribution |
| Sync Pie Chart | `argocd_app_info` by sync_status | Sync distribution |
| Sync Activity | `argocd_app_sync_total` | Sync events over time |
| Reconciliation Time | `argocd_app_reconcile_bucket` | p99 reconciliation duration |
| API Requests | `argocd_app_k8s_request_total` | K8s API call rate |
| Git Fetch Duration | `argocd_git_request_duration_seconds_bucket` | Git fetch latency |
| Controller Memory | `container_memory_usage_bytes` | ArgoCD pod memory |

---

## Create Your Own Dashboard

### Step 1: Create Dashboard JSON

Design your dashboard in Grafana UI first:

1. Open http://localhost:3000
2. Click **+** > **New dashboard**
3. Add panels, configure queries
4. When done: **Dashboard Settings** (gear icon) > **JSON Model**
5. Copy the JSON

### Step 2: Wrap in ConfigMap

```yaml
# monitoring/dashboards/my-dashboard-configmap.yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-dashboard-my-dashboard
  namespace: monitoring
  labels:
    grafana_dashboard: "1"
data:
  my-dashboard.json: |
    {
      "title": "My Dashboard",
      "uid": "my-dashboard-uid",
      ...paste your JSON here...
    }
```

### Step 3: Apply

```bash
kubectl apply -f monitoring/dashboards/my-dashboard-configmap.yaml
```

### Naming Convention

```
File:       monitoring/dashboards/<name>-configmap.yaml
ConfigMap:  grafana-dashboard-<name>
Data key:   <name>.json
UID:        <name>-lab
```

---

## Verify Dashboards

### List All Dashboard ConfigMaps

```bash
kubectl get configmap -n monitoring -l grafana_dashboard=1
```

### Check Sidecar Logs

```bash
kubectl logs -n monitoring deployment/monitoring-grafana -c grafana-sc-dashboard --tail=20
```

### List Dashboards via Grafana API

```bash
# Port-forward Grafana first (in another terminal)
kubectl port-forward svc/monitoring-grafana -n monitoring 3000:80

# Then query the API
curl -s -u admin:admin http://localhost:3000/api/search?type=dash-db | jq '.[].title'
```

### Verify Specific Dashboard

```bash
# By UID
curl -s -u admin:admin http://localhost:3000/api/dashboards/uid/nginx-demo-lab | jq '.dashboard.title'
curl -s -u admin:admin http://localhost:3000/api/dashboards/uid/argocd-overview-lab | jq '.dashboard.title'
```

---

## Accessing Grafana

### Port-Forward (via Taskfile)

```bash
task grafana:ui
```

Open: **http://localhost:3000**

### Login Credentials

| Field | Value |
|-------|-------|
| Username | `admin` |
| Password | `admin` |

### Direct Navigation

| Dashboard | URL |
|-----------|-----|
| Nginx Demo | http://localhost:3000/d/nginx-demo-lab |
| ArgoCD Overview | http://localhost:3000/d/argocd-overview-lab |
| All Dashboards | http://localhost:3000/dashboards |

---

## Configuring Data Sources

### Prometheus (Pre-configured)

Already configured by kube-prometheus-stack. Verify:

1. Open Grafana > **Connections** > **Data sources**
2. Click **Prometheus**
3. URL should be: `http://monitoring-kube-prometheus-prometheus.monitoring:9090`
4. Click **Test** — should show "Data source is working"

### Loki (Pre-configured)

If using loki-stack, verify:

1. Open Grafana > **Connections** > **Data sources**
2. Click **Loki**
3. URL should be: `http://loki.monitoring:3100`
4. Click **Test**

### Add Loki Manually (if missing)

```bash
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: grafana-datasource-loki
  namespace: monitoring
  labels:
    grafana_datasource: "1"
data:
  loki-datasource.yaml: |
    apiVersion: 1
    datasources:
      - name: Loki
        type: loki
        access: proxy
        url: http://loki.monitoring:3100
        isDefault: false
EOF
```

---

## Troubleshooting

### Dashboard Not Appearing

```bash
# 1. Check ConfigMap exists with correct label
kubectl get configmap -n monitoring -l grafana_dashboard=1 | grep nginx

# 2. Check sidecar logs for errors
kubectl logs -n monitoring deployment/monitoring-grafana -c grafana-sc-dashboard --tail=20

# 3. Check ConfigMap data is valid JSON
kubectl get configmap grafana-dashboard-nginx-demo -n monitoring -o jsonpath='{.data.nginx-demo\.json}' | jq . > /dev/null && echo "JSON valid" || echo "JSON INVALID"

# 4. Restart Grafana to force reload
kubectl rollout restart deployment/monitoring-grafana -n monitoring
kubectl rollout status deployment/monitoring-grafana -n monitoring
```

### Dashboard Shows "No Data"

```bash
# 1. Check if the target pods are running
kubectl get pods -n dev
kubectl get pods -n prod

# 2. Deploy apps first if not deployed
task deploy

# 3. Check Prometheus targets
# Open http://localhost:9091/targets (task prometheus:ui)
# Look for your service endpoints

# 4. Test query directly in Prometheus
# Open http://localhost:9091/graph
# Run: kube_pod_status_phase{namespace=~"dev|prod"}
```

### ArgoCD Metrics Not Showing

```bash
# 1. Check ServiceMonitors exist
kubectl get servicemonitor -n monitoring | grep argocd

# 2. Check ArgoCD exposes metrics
kubectl get svc -n argocd | grep metrics

# 3. Verify Prometheus is scraping ArgoCD
# Open Prometheus UI > Status > Targets
# Look for argocd endpoints

# 4. If no metrics service, check ArgoCD Helm values
kubectl get svc -n argocd -l app.kubernetes.io/name=argocd-server
```

### Wrong Data Source

```bash
# Check which data sources Grafana has
curl -s -u admin:admin http://localhost:3000/api/datasources | jq '.[].name'

# Dashboard JSON should reference "Prometheus" (default name)
# If your datasource has a different name, update the dashboard JSON
```

### Full Reset

```bash
# Delete all custom dashboard ConfigMaps
kubectl delete configmap -n monitoring -l grafana_dashboard=1 --field-selector metadata.name!=monitoring-kube-prometheus-*

# Re-apply
kubectl apply -f monitoring/dashboards/nginx-demo-configmap.yaml
kubectl apply -f monitoring/dashboards/argocd-configmap.yaml

# Restart Grafana
kubectl rollout restart deployment/monitoring-grafana -n monitoring
```
