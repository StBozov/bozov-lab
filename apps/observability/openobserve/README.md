# OpenObserve

Stores logs, traces and metrics and shows them in a web UI. One pod with one Longhorn volume. Shared wiring: [`../README.md`](../README.md).

## Files

- `statefulset.yaml`, `service.yaml`: the workload, its volume and its address.
- `ingress.yaml`: routes `observe.bozov-lab.com` to the web UI. Traefik does not trace it, so looking at telemetry does not create more.
- `networkpolicy.yaml`: the allowed flows.

## Network

- The Collector, Traefik and the [query gateway](../query-gateway/README.md) to port 5080. Nothing else in the cluster reaches it.

The public route for `observe.bozov-lab.com` is made in the Cloudflare dashboard. It has no Cloudflare Access application in front, so one password is all that protects the logs: add one before real logs are stored. The hostname is shorter than the `<app>.bozov-lab.com` rule.

## Data and secrets

Keeps everything on its volume, for the retention period set in `statefulset.yaml`. Signs in with the `openobserve-root` Secret.

## Sign in

1. Open `https://observe.bozov-lab.com`.
2. Email: `admin@example.com`.
3. Password: copy it to the clipboard without printing it (PowerShell), then paste it:

```
ssh control "kubectl -n observability get secret openobserve-root -o jsonpath='{.data.ZO_ROOT_USER_PASSWORD}' | base64 -d" | Set-Clipboard
```

Do not change the password inside OpenObserve: the Collector signs in with the Secret and would be refused.

To see data, open **Traces**, **Logs** or **Metrics**, widen the time range and run the search.

If the public address is down, open a tunnel, leave it running and browse to `http://localhost:5080`:

```
ssh -t -L 5080:localhost:5080 control "kubectl -n observability port-forward svc/observability-openobserve 5080:5080"
```

## Operate

```
ssh control "kubectl -n observability logs observability-openobserve-0 --tail=30"
```

## Backup and restore

**There is no backup.** Longhorn's two replicas protect against a failed disk or node, not against deleted data.

## Traps

- At start it logs errors about downloading location databases and templates. The network rules block all internet access on purpose.
- The sign-in is created only when the volume is empty. Changing the Secret later does not change the password inside OpenObserve, and the Collector would then be refused.
