# Crossly Preferences

The preferences service and its own Postgres. Product source and the service's manifests: `textyly/crossly.client.preferences.service`. The database is owned by the lab. Shared wiring: [`../README.md`](../README.md).

## Files

- `ocirepository.yaml`: follows `ghcr.io/textyly/crossly-preferences-manifests`.
- `flux-kustomization.yaml`: applies the service (both objects are named `crossly-preferences`) and sets the host on every Ingress in the artifact.
- `postgres.yaml`: StatefulSet `crossly-preferences-postgres`, one replica, one Longhorn volume. Applied by hand, never through Flux: pruning could delete the database and its data.
- `networkpolicy.yaml`: the allowed flows.

## Network

- Traefik to the service on port 8080.
- The service to its database on port 5432; the database accepts only the service.
- The service may call Auth (`crossly-auth`, port 8080).

Until Auth is deployed, `/api/v1/preferences` answers 401 without a session and 503 with one.

## Data and secrets

On first start an init script creates the user `preferences`, owner of the database `preferences`. The service's own migrations create everything inside it.

| Secret | Keys |
|---|---|
| `crossly-preferences-postgres` | `POSTGRES_PASSWORD` (superuser, operator only), `PREFERENCES_PASSWORD` (the app user) |
| `crossly-preferences` | `DATABASE_URL`, the app user's connection to `crossly-preferences-postgres:5432/preferences`. It contains `PREFERENCES_PASSWORD` |

## Operate

```
ssh control "kubectl -n crossly get deploy crossly-preferences; kubectl -n crossly get sts,pvc; kubectl -n crossly get kustomization crossly-preferences"
ssh control "kubectl -n crossly logs deploy/crossly-preferences --tail=30"
ssh control "kubectl -n crossly logs crossly-preferences-postgres-0 --tail=30"
```

### Connect to the database from Windows

It is reachable only through a tunnel.

1. Open the tunnel and leave it running (keep the `-t`: without it `kubectl` stays on `control` after the connection closes and holds the port):

```
ssh -t -L 15432:localhost:15432 control "kubectl -n crossly port-forward pod/crossly-preferences-postgres-0 15432:5432"
```

2. Put the password on the clipboard without printing it (PowerShell):

```
ssh control "kubectl -n crossly get secret crossly-preferences-postgres -o jsonpath='{.data.PREFERENCES_PASSWORD}' | base64 -d" | Set-Clipboard
```

3. Connect: server `localhost`, port `15432`, user `preferences`, database `preferences`, password from the clipboard. In VS Code use the PostgreSQL extension (`ms-ossdata.vscode-pgsql`), Add Connection; if it complains about SSL set SSL mode to `disable`.

`address already in use` from `kubectl` means a leftover tunnel on `control`: `ssh control "pkill -x kubectl"` (stops every `kubectl` running there). This is the live data; change nothing unless the user asks.

## Backup and restore

**There is no backup.** Longhorn's two replicas protect against a failed disk or node, not against deleted or corrupted data.

## Traps

- The init script and the passwords apply only when the volume is empty. Changing the Secret later does not change the password inside Postgres.
- After a cold start the service restarts until Postgres is ready. That is expected.
