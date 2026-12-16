# Crossly Preferences

The preferences service and its own Postgres. Product source and the service's manifests: `textyly/crossly.client.preferences.service`. The database is owned by the lab. Shared wiring: [`../README.md`](../README.md).

## Files

- `ocirepository.yaml`: follows `ghcr.io/textyly/crossly-preferences-manifests`.
- `flux-kustomization.yaml`: applies the service (both objects are named `crossly-preferences`), sets the host on every Ingress in the artifact and turns telemetry on.
- `postgres.yaml`: StatefulSet `crossly-preferences-postgres`, one replica, one Longhorn volume. Applied by hand, never through Flux: pruning could delete the database and its data.
- `networkpolicy.yaml`: the allowed flows.

## Network

- Traefik to the service on port 8080.
- The service to its database on port 5432; the database accepts only the service.
- The service may call Auth (`crossly-auth`, port 8080).
- The service sends its telemetry to the [Collector](../../observability/collector/README.md) on port 4318.

`/api/v1/preferences` answers 401 without a valid session from [Auth](../auth/README.md), and 503 when Auth cannot be reached.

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

1. Open the tunnel and leave it running:

```
ssh -t -L 15432:localhost:15432 control "kubectl -n crossly port-forward pod/crossly-preferences-postgres-0 15432:5432"
```

2. Put the password on the clipboard without printing it (PowerShell):

```
ssh control "kubectl -n crossly get secret crossly-preferences-postgres -o jsonpath='{.data.PREFERENCES_PASSWORD}' | base64 -d" | Set-Clipboard
```

3. Connect with any Postgres client: server `localhost`, port `15432`, user and database `preferences`, password from the clipboard.

#### In VS Code

Uses the PostgreSQL extension from Microsoft (`ms-ossdata.vscode-pgsql`). Do steps 1 and 2 first.

1. Click the PostgreSQL icon in the left bar, then **Add New Connection**.
2. Fill in:

| Field | Value |
|---|---|
| Server name | `localhost` |
| Authentication type | Password |
| User name | `preferences` |
| Password | paste it, and tick **Save password** |
| Database name | `preferences` |
| Connection name | `lab-preferences` |
| Under **Advanced**: Port | `15432` |
| Under **Advanced**: SSL mode | `disable` |

3. **Test Connection**, then **Save & Connect**.
4. Right-click the connection, choose **New Query**, write SQL and run it with `Ctrl+Shift+E`.

Next time the connection is already saved: open the tunnel and click it.

## Backup and restore

**There is no backup.** Longhorn's two replicas protect against a failed disk or node, not against deleted or corrupted data.

## Traps

- The init script and the passwords apply only when the volume is empty. Changing the Secret later does not change the password inside Postgres.
- After a cold start the service restarts until Postgres is ready. That is expected.
