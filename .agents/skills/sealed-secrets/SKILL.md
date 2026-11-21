---
name: sealed-secrets
description: >-
  Encrypt Kubernetes secrets into SealedSecret manifests using kubeseal for safe
  storage in Git. Use whenever an app needs API keys, passwords, or credentials
  in the homelab GitOps repository.
---

# Sealed Secrets Workflow

Never commit a raw `kind: Secret` to Git. Use `kubeseal` to encrypt secrets into a `SealedSecret` custom resource that only the in-cluster `sealed-secrets-controller` can decrypt.

## Steps

1. **Generate a dry-run Secret and pipe it to `kubeseal`** (avoids writing plaintext secrets to disk):
   ```bash
   kubectl create secret generic <secret-name> \
     --namespace <namespace> \
     --from-literal=<KEY>=<VALUE> \
     --dry-run=client -o yaml \
     | kubeseal \
       --controller-name=sealed-secrets-controller \
       --controller-namespace=kube-system \
       --format yaml > /home/philip/argocd/apps/<app>/sealed-secret.yaml
   ```
2. **Verify the output**:
   - Confirm the generated file has `kind: SealedSecret` and `apiVersion: bitnami.com/v1alpha1`.
   - Confirm no plaintext values appear in `encryptedData`.
   - Validate schema syntax:
     ```bash
     kubectl apply --dry-run=client -f /home/philip/argocd/apps/<app>/sealed-secret.yaml
     ```
3. **Commit and push** `sealed-secret.yaml` to `main`. Once ArgoCD syncs it, `sealed-secrets-controller` creates the corresponding `Secret` in `<namespace>`.

## Core Concepts

- **Base64 Is Not Encryption**: Standard Kubernetes `Secret` `data` fields are only base64-encoded—anyone with Git read access can decode them trivially.
- **Asymmetric Encryption & Scope**: `kubeseal` encrypts using the controller's public certificate. By default (`strict` scope), the ciphertext is bound to both the `metadata.name` and `metadata.namespace`, preventing an encrypted secret from being copied to another namespace or name.
- **In-Cluster Decryption**: `sealed-secrets-controller` holds the private key inside `kube-system` and watches `SealedSecret` objects, reconciling them into standard `Secret` objects in the target namespace.
