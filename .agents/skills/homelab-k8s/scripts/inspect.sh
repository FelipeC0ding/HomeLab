#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || echo "/home/philip/argocd")"
APPS_DIR="$REPO_ROOT/apps"

echo "=== GITOPS APPS IN $APPS_DIR ==="
if [[ -d "$APPS_DIR" ]]; then
  for app_dir in "$APPS_DIR"/*/; do
    app="$(basename "$app_dir")"
    echo "--- $app ---"
    grep -hE '^\s*(image:|type:|port:|targetPort:|nodePort:|host:|path: /|claimName:)' "$app_dir"*.yaml 2>/dev/null \
      | sed 's/^[[:space:]]*/  /' \
      | sort -u || true
  done
else
  echo "Apps directory not found: $APPS_DIR"
fi

echo ""
echo "=== LIVE CLUSTER STATE ==="
if ! command -v kubectl >/dev/null 2>&1; then
  echo "kubectl not found"
  exit 0
fi

echo "--- Nodes ---"
kubectl get nodes -o wide 2>&1 || true

echo ""
echo "--- ArgoCD Applications ---"
kubectl get applications,applicationsets -n argocd 2>&1 || true

echo ""
echo "--- Services (non-system) ---"
kubectl get svc -A --field-selector metadata.namespace!=kube-system 2>&1 || true

echo ""
echo "--- Pods ---"
kubectl get pods -A 2>&1 || true

echo ""
echo "--- PVCs ---"
kubectl get pvc -A 2>&1 || true
