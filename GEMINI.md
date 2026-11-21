# Homelab GitOps Rules (`/home/philip/argocd`)

This repository is the GitOps source of truth for the single-node **k3s** homelab cluster managed by **ArgoCD**.

## Repository & Cluster Rules

- **GitOps First**: Never suggest `kubectl apply`, `kubectl patch`, or `kubectl edit` for permanent changes. [bootstrap/app-set.yaml](file:///home/philip/argocd/bootstrap/app-set.yaml) enables `automated` sync with `prune: true` and `selfHeal: true`, so ArgoCD's controller loop reconciles cluster state back to `main` and reverts manual edits. Temporary `kubectl` commands are only for inspection or emergency testing.
- **ArgoCD Discovery & Namespace Defaults**: `homelab-apps` generates one `Application` per directory under `apps/*` (`recurse: true`) and defaults to `destination.namespace: media`. Apps targeting another namespace must explicitly set `metadata.namespace` in their manifests. Changes take effect after pushing to `main`.
- **No Plaintext Secrets**: Never commit `kind: Secret` with plaintext or base64-encoded credentials. Use `kubeseal` to produce a `SealedSecret` (asymmetric encryption with the cluster's public key, decrypted in-cluster by `sealed-secrets-controller`). See the `sealed-secrets` skill.
- **Ingress & Service Exposure**: k3s runs with `--disable=traefik`, so `Ingress` objects have no active controller. Expose services using `type: LoadBalancer` (k3s ServiceLB) or `type: NodePort`.
- **Container & Storage Defaults**: Use `PUID: "1000"`, `PGID: "1000"`, and `TZ: "Europe/London"` for LinuxServer/media containers so container processes match host UID/GID ownership on `hostPath` volumes (`/home/philip/jellyfin/`). Apps under `/storage/` (e.g., Nextcloud) may require `fsGroup: 33` (`www-data`).
