# Crossly on the lab

Crossly is an open-source cross-stitch pattern editor. This folder documents only how it is wired on this cluster.

**Product knowledge lives in the Crossly hub repository** (GitHub `textyly/crossly`, local clone `C:\dev\textyly\crossly`): start at its `AGENTS.md`. Each service's manifests are in its own repository's `deploy/k8s/`. Do not copy product facts here. The dependency runs one way: this repository may refer to Crossly, but the Crossly repositories must never mention this lab, its domain or its hardware.

## Components

| Component | What it is | Docs |
|---|---|---|
| `ui` | The web editor | [`ui/README.md`](ui/README.md) |
| `preferences` | Preferences service and its Postgres | [`preferences/README.md`](preferences/README.md) |

Not deployed yet. Each needs its own folder here:

| Service | Needs on the lab |
|---|---|
| Auth | Its own Postgres; Secrets, including Google OAuth credentials and the consent screen; network rules, including Preferences reaching it; Flux wiring |
| Patterns | Its own MongoDB (the official image runs on the Pi 5's arm64 CPUs); Secrets; network rules; Flux wiring |

## Shared by all components

| | |
|---|---|
| Namespace | `crossly`. Pod Security enforces `baseline` and only warns and audits `restricted`; every current workload, Postgres included, meets `restricted` |
| Public address | `https://crossly.bozov-lab.com`. No email is set up for this domain, so wherever a contact address is required use an existing mailbox |
| Routing | Cloudflare route to `http://traefik.kube-system.svc.cluster.local:80`, then each service's Ingress. Traefik sends `/api/v1/preferences` to Preferences, `/otlp` to the [telemetry Collector](../observability/README.md) and everything else to the UI. The product manifests default to host `crossly.localhost`; each Flux Kustomization patches it to `crossly.bozov-lab.com` |
| Delivery | One `OCIRepository` and one `Kustomization` per service, following `ghcr.io/textyly/crossly-<service>-manifests`, tag `main`, every 2 minutes, anonymously. Applied as ServiceAccount `flux-apply` with prune and health wait on. A merge to the service's `main` goes live within a few minutes |
| Images | `ghcr.io/textyly/crossly-<service>`, public, tagged `main-<short-sha>-<unix-timestamp>` |
| Network | Default-deny for ingress and egress, plus DNS. Each component adds only its own flows |
| Secrets | Created with `kubectl` in `crossly`, values generated on `control` and never committed. Kubernetes Secrets are the only store: there is no secret manager, and k3s does not encrypt them at rest. Back one up by reading it and keeping it in a password manager |
| Quota | See [`apps/registry.md`](../registry.md) |

## Files

This folder holds what all components share: namespace, quota, limit range, the default-deny and DNS rules and the `flux-apply` permissions. It is applied by hand from here (`kubectl apply -k apps/crossly`), together with the component folders listed in `kustomization.yaml`.

## Check

```
ssh control "kubectl -n crossly get pods,svc,ingress,resourcequota"
curl -I https://crossly.bozov-lab.com/
```

Delivery progress is tracked in the Crossly repository (`PLAN.md`) and on the project board `textyly/projects/1`, not here.
