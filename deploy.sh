#!/usr/bin/env bash
# deploy.sh — Deploys the full home lab monitoring stack
# Run from the root of this repo: bash scripts/deploy.sh

set -e

NAMESPACE_MONITORING="monitoring"
NAMESPACE_WEB="web"

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║   Home Lab Monitoring Stack — Deploy     ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# ── 1. Prerequisites check ─────────────────────
echo "[1/6] Checking prerequisites..."
for cmd in kubectl helm; do
  if ! command -v "$cmd" &>/dev/null; then
    echo "  ✗ '$cmd' not found. Please install it first."
    exit 1
  fi
done
echo "  ✓ kubectl and helm found"

# ── 2. Helm repos ──────────────────────────────
echo ""
echo "[2/6] Adding Helm repos..."
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts --force-update
helm repo update
echo "  ✓ Repos updated"

# ── 3. Namespaces ──────────────────────────────
echo ""
echo "[3/6] Creating namespaces..."
kubectl create namespace "$NAMESPACE_MONITORING" --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace "$NAMESPACE_WEB" --dry-run=client -o yaml | kubectl apply -f -
echo "  ✓ Namespaces ready"

# ── 4. Sample webpage ──────────────────────────
echo ""
echo "[4/6] Deploying sample webpage..."
kubectl apply -f webpage/webpage.yaml
kubectl rollout status deployment/sample-webpage -n "$NAMESPACE_WEB" --timeout=120s
echo "  ✓ Webpage deployed"

# ── 5. Blackbox Exporter ───────────────────────
echo ""
echo "[5/6] Deploying Blackbox Exporter..."
helm upgrade --install blackbox prometheus-community/prometheus-blackbox-exporter \
  -n "$NAMESPACE_MONITORING" \
  -f blackbox/values.yaml \
  --wait --timeout 5m
echo "  ✓ Blackbox Exporter deployed"

# ── 6. kube-prometheus-stack ───────────────────
echo ""
echo "[6/6] Deploying Prometheus + Grafana (this takes a few minutes)..."
helm upgrade --install kube-prometheus-stack prometheus-community/kube-prometheus-stack \
  -n "$NAMESPACE_MONITORING" \
  -f prometheus-grafana/values.yaml \
  --wait --timeout 15m
echo "  ✓ Prometheus + Grafana deployed"

# ── Done ───────────────────────────────────────
NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[?(@.type=="InternalIP")].address}')

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║              ✓ Stack Ready!              ║"
echo "╚══════════════════════════════════════════╝"
echo ""
echo "  Grafana:      http://${NODE_IP}:32000"
echo "  Webpage:      http://${NODE_IP}:32080"
echo "  Blackbox UI:  kubectl port-forward svc/blackbox-prometheus-blackbox-exporter 9115:9115 -n monitoring"
echo ""
echo "  Grafana login: admin / homelab123"
echo ""
echo "  Next steps:"
echo "    1. Open Grafana and import dashboard ID 7587 (Blackbox Exporter)"
echo "    2. Or import grafana-dashboards/webpage-monitor.json for a custom view"
echo ""
