# App registry and resource budget

One row per app. Check it before choosing a name, hostname, port or quota, and change it in the same commit as the app. Numbers are what was measured when the budget was set; re-check live state before relying on them.

**Last confirmed against the live cluster: 2026-12-16** (update it whenever the live state is checked and the table still matches).

## Capacity

| Resource | Total | Notes |
|---|---|---|
| CPU | 12 cores | 3 workers with 4 each. `control` is tainted and runs no apps |
| Memory | about 46.8 GiB | 3 workers with about 15.6 GiB allocatable each |
| Storage | about 490 GB usable | Longhorn over the workers' NVMe drives, 2 replicas per volume (see [`cluster/longhorn`](../cluster/longhorn/README.md)) |

**Budget rule:** keep the sum of app *requests* under about 65% of the CPU and memory totals, so the remaining two workers can still run everything if one fails. Keep app storage under about 80% of usable storage. Limits may overcommit; requests may not.

| | CPU | Memory | Storage |
|---|---|---|---|
| Platform reserve (Longhorn, Traefik, Headlamp, cloudflared, DNS) | 2.5 | 6 GiB | n/a |
| Assignable to apps (65% of total, minus the reserve) | about 5.3 | about 24 GiB | about 390 GB |

## Apps

This table is the single source for every app's quota. An app's own `README.md` points here instead of repeating the numbers. Status `live` means it exists on the cluster now; `planned` means the allocation is reserved but nothing is applied yet.

| App | Status | Namespace | Hostnames | NodePorts | CPU requests / limits | Memory requests / limits | Storage | Flux path | Components | Docs |
|---|---|---|---|---|---|---|---|---|---|---|
| Platform | live | `longhorn-system`, `kube-system`, `cloudflare-tunnel`, `flux-system` | none (admin UIs on NodePorts) | 30219 (Longhorn), 30519 (Headlamp) | reserve 2.5 | reserve 6 GiB | n/a | n/a | n/a | `cluster/README.md` |
| Tunnel test page | live | `tunnel-test` | `test.bozov-lab.com` | none | 0.005 / none | 16 MiB / none | none | n/a | n/a | `cluster/tunnel-test/README.md` |
| Crossly | live | `crossly` | `crossly.bozov-lab.com` | none | 2 / 8 | 4 GiB / 8 GiB | 20 GiB in at most 6 PVCs; at most 30 pods | `apps/crossly` | `ui`, `auth`, `preferences`, `patterns` | `apps/crossly/README.md` |
| Telemetry | live | `observability` | `observe.bozov-lab.com`, `crossly.bozov-lab.com/otlp` | none | 0.6 / 3.5 | 1 GiB / 3.5 GiB | 10 GiB in at most 2 PVCs; at most 10 pods | `apps/observability` | `collector`, `cluster-metrics`, `openobserve`, `query-gateway` | `apps/observability/README.md` |
| **Unallocated** | | | | | about 2.7 | about 19 GiB | about 360 GB | | | |

## Adding a row

Fill every column. A new app must not push the unallocated row below zero; if it would, either shrink another app's quota deliberately or raise the budget here first, with a reason.
