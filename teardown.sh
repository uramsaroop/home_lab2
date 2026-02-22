#!/usr/bin/env bash
# teardown.sh — Removes the full home lab monitoring stack

set -e

echo ""
echo "⚠  This will delete the monitoring stack and all data."
read -r -p "   Are you sure? [y/N] " confirm
if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
  echo "Aborted."
  exit 0
fi

echo ""
echo "Removing Helm releases..."
helm uninstall kube-prometheus-stack -n monitoring 2>/dev/null && echo "  ✓ kube-prometheus-stack removed" || echo "  – kube-prometheus-stack not found"
helm uninstall blackbox -n monitoring 2>/dev/null && echo "  ✓ blackbox removed" || echo "  – blackbox not found"

echo ""
echo "Removing namespaces..."
kubectl delete namespace monitoring --ignore-not-found
kubectl delete namespace web --ignore-not-found

echo ""
echo "✓ Teardown complete."
