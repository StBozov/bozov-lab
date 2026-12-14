# Telemetry on the lab

Logs, traces and metrics for every app on the cluster. Apps and [Traefik](../../cluster/traefik/README.md) send OpenTelemetry data to the Collector, and the Collector pushes it to OpenObserve.

## Components

| Component | What it is | Docs |
|---|---|---|
| `collector` | OpenTelemetry Collector, the only address apps send to | [`collector/README.md`](collector/README.md) |
| `cluster-metrics` | Reads CPU, memory and state of nodes and pods | [`cluster-metrics/README.md`](cluster-metrics/README.md) |
| `openobserve` | Stores the data and shows it in a web UI | [`openobserve/README.md`](openobserve/README.md) |

## Shared by all components

| | |
|---|---|
| Namespace | `observability` |
| Public address | `observe.bozov-lab.com` for the OpenObserve UI, protected by its own sign-in only. The Collector accepts browser data, unprotected, on `crossly.bozov-lab.com/otlp` |
| Delivery | Applied by hand, not through Flux: `kubectl apply -k apps/observability` |
| Network | Default-deny for ingress and egress, plus DNS. Each component adds only its own flows |
| Secrets | `openobserve-root`, keys `ZO_ROOT_USER_EMAIL` and `ZO_ROOT_USER_PASSWORD`: the OpenObserve sign-in, used by both components. Created before the pods can start |
| Quota | See [`apps/registry.md`](../registry.md) |

Create the Secret. The password is generated on `control` and never shown (PowerShell):

```
ssh control 'kubectl -n observability create secret generic openobserve-root --from-literal=ZO_ROOT_USER_EMAIL=admin@example.com --from-literal=ZO_ROOT_USER_PASSWORD=Aa1-$(openssl rand -hex 16)'
```

How to sign in: [`openobserve/README.md`](openobserve/README.md).

## Check

```
ssh control "kubectl -n observability get pods,svc,pvc,resourcequota"
```
