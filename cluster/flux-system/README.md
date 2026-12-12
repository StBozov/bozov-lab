# Flux

GitOps, v2.10.0, namespace `flux-system`, with only `source-controller` and `kustomize-controller`.

## Files

- `flux-install.yaml`: generated with `flux install --export --components=source-controller,kustomize-controller`, about 155 KB. **Never read it.**
- `kustomization.yaml`: adds `--default-service-account=flux-apply`, so a Kustomization that names no ServiceAccount fails instead of running as cluster-admin.

## Install and upgrade

Regenerate the file with the new CLI version, then apply with `kubectl apply --server-side` (the CRDs are too large for a plain apply):

```
kubectl kustomize cluster/flux-system | ssh control "kubectl apply --server-side -f -"
```

How an app is wired to Flux: [`apps/README.md`](../../apps/README.md).

## Operate

```
ssh control "kubectl get ocirepository,kustomization -A"
ssh control "kubectl -n flux-system logs deploy/kustomize-controller --tail=30"
```
