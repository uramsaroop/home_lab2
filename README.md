# Home Lab Monitoring Stack
> k3s + Prometheus + Grafana + Blackbox Exporter

## Stack Overview

```
┌─────────────────────────────────────────────┐
│                  k3s Node                   │
│                                             │
│  ┌──────────┐    ┌───────────────────────┐  │
│  │   web    │    │      monitoring       │  │
│  │namespace │    │       namespace       │  │
│  │          │    │                       │  │
│  │  nginx   │◄───│  Blackbox Exporter    │  │
│  │ webpage  │    │  (HTTP probe)         │  │
│  └──────────┘    │                       │  │
│                  │  Prometheus           │  │
│                  │  (scrapes blackbox)   │  │
│                  │                       │  │
│                  │  Grafana              │  │
│                  │  (dashboards)         │  │
│                  └───────────────────────┘  │
└─────────────────────────────────────────────┘
```

## Hardware Options

### Option A: Desktop Ubuntu (Recommended to start)
- Easiest path — k3s installs directly, no extra config
- Full x86 performance, no resource constraints

### Option B: Raspberry Pi
- Pi 4 (4GB+) recommended for this stack
- Requires 64-bit OS: use **Raspberry Pi OS Lite (64-bit)** or **Ubuntu Server 22.04 arm64**
- All Helm charts used here have arm64 images ✓

---

## Prerequisites

- Ubuntu desktop or Raspberry Pi with 64-bit OS
- `kubectl`, `helm` installed (script below handles this)
- At least **2GB RAM free**, **10GB disk**

---

## Step 1 — Install k3s

```bash
# Install k3s (single-node, no traefik — we'll use NodePort for simplicity)
curl -sfL https://get.k3s.io | sh -s - --disable traefik

# Wait for node to be ready
sudo k3s kubectl get node

# Set up kubeconfig for your user
mkdir -p ~/.kube
sudo cp /etc/rancher/k3s/k3s.yaml ~/.kube/config
sudo chown $USER:$USER ~/.kube/config

# Verify
kubectl get nodes
```

> **Raspberry Pi extra step:** Enable cgroups before installing k3s
> ```bash
> # Edit /boot/firmware/cmdline.txt (Ubuntu) or /boot/cmdline.txt (Pi OS)
> # Add to the end of the existing line (do NOT add a new line):
> # cgroup_enable=cpuset cgroup_enable=memory cgroup_memory=1
> sudo reboot
> ```

---

## Step 2 — Install Helm

```bash
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
helm version
```

---

## Step 3 — Add Helm Repos

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo add stable https://charts.helm.sh/stable
helm repo update
```

---

## Step 4 — Create Namespaces

```bash
kubectl create namespace monitoring
kubectl create namespace web
```

---

## Step 5 — Deploy the Sample Webpage

```bash
kubectl apply -f webpage/webpage.yaml
```

Verify it's running:
```bash
kubectl get pods -n web
kubectl get svc -n web
```

---

## Step 6 — Deploy Blackbox Exporter

```bash
helm install blackbox prometheus-community/prometheus-blackbox-exporter \
  -n monitoring \
  -f blackbox/values.yaml
```

---

## Step 7 — Deploy kube-prometheus-stack (Prometheus + Grafana)

```bash
helm install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring \
  -f prometheus-grafana/values.yaml \
  --timeout 10m
```

This may take 3-5 minutes for all pods to start.

```bash
# Watch pods come up
kubectl get pods -n monitoring -w
```

---

## Step 8 — Access Grafana

```bash
# Get your node's IP
hostname -I | awk '{print $1}'
```

Open browser: `http://<NODE-IP>:32000`

- **Username:** `admin`
- **Password:** `homelab123` *(change in prometheus-grafana/values.yaml)*

---

## Step 9 — Import the Blackbox Dashboard

1. In Grafana → **Dashboards** → **Import**
2. Enter dashboard ID: **`7587`**
3. Select your Prometheus datasource
4. Click **Import**

Or import the custom dashboard from `grafana-dashboards/webpage-monitor.json`.

---

## Useful Commands

```bash
# Check all monitoring pods
kubectl get pods -n monitoring

# Check webpage pod
kubectl get pods -n web

# View Blackbox probe targets
kubectl port-forward svc/blackbox-prometheus-blackbox-exporter 9115:9115 -n monitoring
# Then open: http://localhost:9115/targets

# Reload Prometheus config (if you edit values)
kubectl rollout restart deployment/kube-prometheus-stack-prometheus -n monitoring

# Uninstall everything
helm uninstall kube-prometheus-stack -n monitoring
helm uninstall blackbox -n monitoring
kubectl delete namespace monitoring web
```

---

## Expanding Later

When you're ready to add more Blackbox targets, edit `prometheus-grafana/values.yaml` and add entries under `additionalScrapeConfigs`:

```yaml
- targets:
  - 192.168.1.1      # your router
  - 8.8.8.8          # DNS check
```

Then upgrade:
```bash
helm upgrade kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  -n monitoring -f prometheus-grafana/values.yaml
```
