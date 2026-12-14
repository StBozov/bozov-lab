# Collector

The OpenTelemetry Collector (`contrib` distribution). Apps send to it over OTLP: `http://observability-collector.observability.svc.cluster.local:4318` (HTTP) or port 4317 (gRPC). Shared wiring: [`../README.md`](../README.md).

## Files

- `config.yaml`: what it receives and where it sends. Kustomize turns it into a ConfigMap whose name changes with the content, so applying a change restarts the pod.
- `deployment.yaml`, `service.yaml`: the workload, on two different nodes, and its address. An update replaces one pod at a time, without an extra one, to stay within the quota.
- `poddisruptionbudget.yaml`: keeps one pod running while a node is drained.
- `ingress.yaml`: the public paths for the browser. Traefik does not trace them, so sending telemetry does not create more.
- `networkpolicy.yaml`: the allowed flows.

## Network

- Pods in `crossly` to ports 4317 and 4318. An app's namespace also needs an egress rule to reach it.
- Traefik to port 4319, which takes browser data only: `https://crossly.bozov-lab.com/otlp/v1/traces`, `/otlp/v1/logs` and `/otlp/v1/metrics`.
- Traefik and the [cluster metrics pod](../cluster-metrics/README.md) to port 4318.
- The Collector to OpenObserve on port 5080.

## Data and secrets

Stores nothing. Reads the `openobserve-root` Secret to sign in to OpenObserve.

## Operate

```
ssh control "kubectl -n observability logs deploy/observability-collector --tail=30"
```

## Backup and restore

None.

## Traps

- The public paths have no sign-in, size limit or rate limit: anyone can write to them. Deleting the Ingress closes them.
- Data waiting to be sent is held in memory, so it is lost if the pod restarts while OpenObserve is down.
