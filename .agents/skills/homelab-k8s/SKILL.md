---
name: homelab-k8s
description: >-
  Explains the architecture, GitOps workflow, networking, storage, and live
  state of this homelab Kubernetes (k3s) cluster. Use when the user asks how the
  homelab setup works, where an app is hosted or exposed, how ArgoCD syncs
  manifests, or how to inspect and troubleshoot homelab services.
---

# Homelab Kubernetes Setup

This repository (`/home/philip/argocd`) is the GitOps source of truth for a single-node **k3s** homelab cluster managed by **ArgoCD**.

## Live Discovery (Run First)

App deployments, ports, images, and storage mounts change over time. Before answering questions about currently deployed apps, endpoints, or cluster health, run:

```bash
/home/philip/argocd/.agents/skills/homelab-k8s/scripts/inspect.sh
```

(See [scripts/inspect.sh](./scripts/inspect.sh).)

## Stable Cluster Architecture

- **Cluster**: Single-node **k3s** on `delloptiplex` (LAN `192.168.1.136`, Tailscale `100.77.143.83`).
- **Ingress**: k3s runs with `--disable=traefik` (`/etc/systemd/system/k3s.service`). `Ingress` manifests in app folders have no active ingress controller, so external access uses **ServiceLB** (`LoadBalancer`) and **NodePort**.
- **Local Registry**: `/etc/rancher/k3s/registries.yaml` mirrors `localhost:5000` to `http://localhost:5000` for locally built images.
- **Add-ons**: `cert-manager`, `sealed-secrets-controller`, `local-path-provisioner` (`local-path` default `StorageClass`), and `metrics-server`.

## GitOps Flow (ArgoCD)

[bootstrap/app-set.yaml](file:///home/philip/argocd/bootstrap/app-set.yaml) defines the `homelab-apps` `ApplicationSet` in the `argocd` namespace:

1. Watches `https://github.com/FelipeC0ding/HomeLab.git` (`main` branch).
2. Generates one ArgoCD `Application` per directory under `apps/*` (`recurse: true`).
3. Targets the `media` namespace by default (`CreateNamespace=true`).
4. Uses `automated` sync (`prune: true`, `selfHeal: true`) — pushing to `main` updates the cluster automatically, and manual cluster edits are reverted.

## Storage Conventions

- **Media & `*arr` stack**: Primarily `hostPath` volumes under `/home/philip/jellyfin/` (plus `local-path` PVCs where configured).
- **App data**: `hostPath` volumes under `/storage/` (e.g., Nextcloud and Blackboard Sync, with `fsGroup: 33` for `www-data` compatibility).

## Core Concepts

- **GitOps Reconciliation**: ArgoCD continuously compares Git (`main`) against live cluster state and reconciles drift automatically (`selfHeal: true`).
- **Service Exposure without Ingress**: With Traefik disabled, `ServiceLB` binds a `LoadBalancer` Service's port directly on the k3s host interface, while `NodePort` exposes a high port (`30000–32767`).
- **`hostPath` vs. CSI Storage**: `hostPath` mounts a local directory directly into a Pod (simple for single-node homelabs, but ties pods to one node and requires matching host UID/GIDs).
