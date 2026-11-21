---
name: add-homelab-app
description: >-
  Scaffold and validate new Kubernetes app manifests under apps/<name>/ for
  ArgoCD ApplicationSet discovery. Use when adding a new service or application
  to the homelab GitOps repository.
---

# Add a Homelab App

Use this workflow when adding a new application to `/home/philip/argocd/apps/<name>/`.

## Steps

1. **Create the app directory**:
   ```bash
   mkdir -p /home/philip/argocd/apps/<name>
   ```
2. **Author manifests** (`deployment.yaml`, `service.yaml`, and optionally `pvc.yaml` or `sealed-secret.yaml`):
   - **Namespace**: [bootstrap/app-set.yaml](file:///home/philip/argocd/bootstrap/app-set.yaml) targets `media` by default. If the app belongs in a different namespace, set `metadata.namespace` explicitly in every manifest.
   - **Exposure**: k3s runs with `--disable=traefik`, so use `type: LoadBalancer` (ServiceLB) or `type: NodePort` instead of `Ingress`.
   - **Container defaults**: For LinuxServer/media containers, set `PUID: "1000"`, `PGID: "1000"`, `TZ: "Europe/London"`.
   - **Secrets**: Never commit plaintext `kind: Secret`; use `kubeseal` (see the `sealed-secrets` skill).
3. **Validate manifests client-side before committing**:
   ```bash
   kubectl apply --dry-run=client -f /home/philip/argocd/apps/<name>/
   ```
4. **Commit and push to `main`**:
   - ArgoCD's `homelab-apps` `ApplicationSet` watches `apps/*` (`recurse: true`) on `main` and creates/syncs the `Application` automatically.
5. **Verify sync**:
   ```bash
   kubectl get application <name> -n argocd
   kubectl get pods,svc -n <namespace> -l app=<name>
   ```

## Core Concepts

- **Resource Hierarchy**: `Deployment` declares desired state → `ReplicaSet` maintains pod count → `Pod` runs the container(s).
- **`Service` Selector Matching**: A `Service` routes traffic to `Pod`s whose `metadata.labels` match the Service's `spec.selector`; a label mismatch results in empty `Endpoints` (`kubectl get endpoints`).
- **`ApplicationSet` Discovery**: ArgoCD's Git directory generator scans `apps/*`, turning each folder into an independent `Application` reconciled by `automated` sync (`prune: true`, `selfHeal: true`).
