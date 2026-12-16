# Crossly Patterns

The patterns service and its own MongoDB. Product source and the service's manifests: `textyly/crossly.private.persistence.service`. The database is owned by the lab. Shared wiring: [`../README.md`](../README.md).

## Files

- `ocirepository.yaml`: follows `ghcr.io/textyly/crossly-patterns-manifests`.
- `flux-kustomization.yaml`: applies the service, sets the host and turns telemetry on.
- `mongodb.yaml`: StatefulSet `crossly-patterns-mongo`, one instance, one Longhorn volume. Applied by hand, never through Flux: pruning could delete the database and its data.
- `networkpolicy.yaml`: the allowed flows.

## Network

- Traefik to the service on port 8080.
- The service to its database on port 27017; the database accepts only the service.
- The service to [Auth](../auth/README.md) on port 8080.
- The service to the [Collector](../../observability/collector/README.md) on port 4318.

## Data and secrets

On first start an init script creates the user `patterns`, which may read and write only the database `patterns`. The service's own migrations create everything inside it. The database has no backup.

| Secret | Keys |
|---|---|
| `crossly-patterns-mongo` | `MONGO_ROOT_PASSWORD` (the `root` user, operator only), `PATTERNS_PASSWORD` (the app user) |
| `crossly-patterns` | `DATABASE_URL`, the app user's connection |

Create both Secrets before applying. The passwords are generated on `control` and never shown (PowerShell):

```
ssh control 'r=$(openssl rand -hex 24); a=$(openssl rand -hex 24); kubectl -n crossly create secret generic crossly-patterns-mongo --from-literal=MONGO_ROOT_PASSWORD=$r --from-literal=PATTERNS_PASSWORD=$a && kubectl -n crossly create secret generic crossly-patterns --from-literal=DATABASE_URL=mongodb://patterns:$a@crossly-patterns-mongo:27017/patterns'
```

## Operate

```
ssh control "kubectl -n crossly get deploy crossly-patterns; kubectl -n crossly get sts,pvc; kubectl -n crossly get kustomization crossly-patterns"
ssh control "kubectl -n crossly logs deploy/crossly-patterns --tail=30"
ssh control "kubectl -n crossly logs crossly-patterns-mongo-0 --tail=30"
```

## Traps

- After a cold start the service restarts until MongoDB is ready. That is expected.
- The init script and the passwords apply only when the volume is empty. Changing a Secret later does not change the password inside MongoDB.
- Anyone can create a guest and save patterns: nothing limits their number or how often they are saved, so the volume can be filled.
