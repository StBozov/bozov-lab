# Crossly Auth

The sign-in service and its own Postgres. Product source and the service's manifests: `textyly/crossly.client.auth.service`. The database is owned by the lab. Shared wiring: [`../README.md`](../README.md).

## Files

- `ocirepository.yaml`: follows `ghcr.io/textyly/crossly-auth-manifests`.
- `flux-kustomization.yaml`: applies the service, sets the host, the public address and the request limit, and turns telemetry on.
- `ratelimit.yaml`: Traefik Middleware that limits requests per visitor, by the address Cloudflare passes on.
- `postgres.yaml`: StatefulSet `crossly-auth-postgres`, one replica, one Longhorn volume. Applied by hand, never through Flux: pruning could delete the database and its data.
- `backup.yaml`: hourly dump of the database to its own volume, one file per day.
- `networkpolicy.yaml`: the allowed flows.

## Network

- Traefik, Preferences and Patterns to the service on port 8080.
- The service to its database on port 5432; the database accepts only the service and the backup.
- The service to the [Collector](../../observability/collector/README.md) on port 4318.
- The service to the internet on port 443, for Google sign-in.

`/api/v1/auth/validate` has no public route: the other services reach it inside the cluster.

## Data and secrets

On first start an init script creates the user `auth`, owner of the database `auth`. The service's own migrations create everything inside it.

| Secret | Keys |
|---|---|
| `crossly-auth-postgres` | `POSTGRES_PASSWORD` (superuser, operator and backup), `AUTH_PASSWORD` (the app user) |
| `crossly-auth` | `DATABASE_URL`, the app user's connection; `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` once Google sign-in is set up |

Create both database Secrets before applying. The passwords are generated on `control` and never shown (PowerShell):

```
ssh control 'p=$(openssl rand -hex 24); a=$(openssl rand -hex 24); kubectl -n crossly create secret generic crossly-auth-postgres --from-literal=POSTGRES_PASSWORD=$p --from-literal=AUTH_PASSWORD=$a && kubectl -n crossly create secret generic crossly-auth --from-literal=DATABASE_URL=postgres://auth:$a@crossly-auth-postgres:5432/auth'
```

## Operate

```
ssh control "kubectl -n crossly get deploy crossly-auth; kubectl -n crossly get sts,pvc,cronjob; kubectl -n crossly get kustomization crossly-auth"
ssh control "kubectl -n crossly logs deploy/crossly-auth --tail=30"
ssh control "kubectl -n crossly logs crossly-auth-postgres-0 --tail=30"
```

## Backup and restore

The dumps in the `crossly-auth-backup` volume protect against deleted or damaged data, **not against losing the cluster**. To keep a copy on the PC:

```
ssh control "kubectl -n crossly exec crossly-auth-postgres-0 -- pg_dump -U postgres auth | gzip > auth.sql.gz"
scp control:auth.sql.gz .
```

To restore into an empty database, stop the service, then pipe the dump into `psql -U postgres -d auth` in the database pod.

## Traps

- Each Traefik instance counts requests on its own, so a visitor gets the limit in `ratelimit.yaml` once per instance.
- The init script and the passwords apply only when the volume is empty. Changing a Secret later does not change the password inside Postgres.
- The hourly dump runs only while the lab is on.
- After a cold start the service restarts until Postgres is ready. That is expected.
