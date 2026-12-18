# Crossly UI

The web editor, served as static files. Product source and manifests: `textyly/crossly.ui`. Shared wiring: [`../README.md`](../README.md).

## Files

- `ocirepository.yaml`: follows `ghcr.io/textyly/crossly-ui-manifests` (`OCIRepository` `crossly-ui`).
- `flux-kustomization.yaml`: applies it (`Kustomization` `crossly-ui`) and sets the Ingress host.
- `networkpolicy.yaml`: Traefik may reach the UI on port 8080.

## Network

In: Traefik only. Out: DNS only.

## Data and secrets

None. The UI is stateless.

## Operate

```
ssh control "kubectl -n crossly get deploy crossly-ui; kubectl -n crossly get kustomization crossly-ui"
ssh control "kubectl -n crossly logs deploy/crossly-ui --tail=30"
```

## Backup and restore

Nothing to back up: it is rebuilt from the published artifact.
