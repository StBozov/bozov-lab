---
name: app-crossly
description: How Crossly is wired on the bozov-lab cluster - namespace and its fencing, its services (the UI, and Preferences with its own Postgres), public hostname crossly.bozov-lab.com and its Cloudflare route, Flux following each service's published manifest artifact, databases, network rules and secrets. Use for any change to Crossly on the lab cluster or to find out what of Crossly is deployed there. The product itself (services, images, settings, delivery plan) is documented in the Crossly repository, not here.
---

# Crossly on the lab

Crossly is an open-source cross-stitch pattern editor. **Product knowledge lives in the Crossly hub repository** (GitHub `textyly/crossly`, local clone `C:\dev\textyly\crossly`): read its skill `.claude/skills/crossly-delivery/SKILL.md` and each service's manifests in its own repository's `deploy/k8s/` (`textyly/crossly.ui`, `textyly/crossly.client.preferences.service`). This skill covers only what is specific to this cluster. Do not copy product facts here. For rules shared by all apps (quota, naming, checklist), use `lab-deploy-app`.

## Wiring

The namespace, quota, limit range, network policies, the Flux sync, the UI, Preferences with its Postgres, and the Cloudflare route are applied. The registry in `lab-deploy-app` is the single place for Crossly's quota; do not repeat it here.

| | |
|---|---|
| Namespace | `crossly`, applied by hand from `apps/crossly/` in this repository (the product manifests do not create it). Pod Security enforces `baseline` and only warns and audits `restricted`; every current workload, Postgres included, meets `restricted` |
| Public address | `https://crossly.bozov-lab.com`. No email is set up for this domain, so wherever a contact address is required use an existing mailbox |
| Cloudflare route | `crossly.bozov-lab.com` to the ingress controller, `http://traefik.kube-system.svc.cluster.local:80`; the product's Ingress then matches the hostname |
| Ingress host | The product manifests default to `crossly.localhost`. Each Flux Kustomization overrides it to `crossly.bozov-lab.com` with a patch: the UI's targets its Ingress `crossly`, Preferences' targets every Ingress in its artifact. Traefik routes `/api/v1/preferences` to Preferences and everything else to the UI |
| Images | `ghcr.io/textyly/crossly-<service>`, public, tagged `main-<short-sha>-<unix-timestamp>` (these exist already) |
| Flux | One `OCIRepository` and one `Kustomization` per service, each following `ghcr.io/textyly/crossly-<service>-manifests`, tag `main`, every 2 minutes, anonymously (public packages, no credentials), applied as ServiceAccount `flux-apply` with prune and health wait on. UI: `OCIRepository` `crossly-ui`, `Kustomization` `crossly`. Preferences: both named `crossly-preferences`. Each service's CI publishes its artifact with each image, so a merge to `main` goes live within a few minutes |
| Secrets | Created with `kubectl` in `crossly`, values generated on `control` and never committed. Kubernetes Secrets are the only store: there is no secret manager, and k3s does not encrypt them at rest. To back one up, read it (see below) and keep it in a password manager. `crossly-preferences-postgres`: `POSTGRES_PASSWORD` (superuser, operator only), `PREFERENCES_PASSWORD` (the app user). `crossly-preferences`: `DATABASE_URL`, the app user's connection to `crossly-preferences-postgres:5432/preferences` |
| Databases | Lab-owned, applied by hand from `apps/crossly/`, never through Flux, because pruning could delete a database and its data. One server per service. Preferences: StatefulSet `crossly-preferences-postgres` (`apps/crossly/preferences/postgres.yaml`), Postgres 19 pinned by digest, one 1 GiB Longhorn volume, running as user 70. On first start an init script creates the app user `preferences`, owner of the database `preferences`; the service's own migrations create everything inside it |
| Network | Default-deny plus, per service: Traefik to the service's port 8080; the service to its own database; the database accepting only its service. Preferences may also call Auth (`crossly-auth`, port 8080) once Auth exists |

## Where things live

- This repository, `apps/crossly/`: what all services share, namely the namespace, quota, limit range, the default-deny and DNS rules and the `flux-apply` permissions.
- This repository, `apps/crossly/<service>/` (`ui/`, `preferences/`): one folder per service with its network rules, its database if it has one, and its Flux wiring. A new service gets a new folder, listed in `apps/crossly/kustomization.yaml`.
- Each service's repository, `deploy/k8s/`: its Deployment, Service, Ingress and non-secret settings, published as its manifest artifact.

## Lab-side work per service

What each Crossly service needs on this cluster. The Crossly repositories deliberately know nothing about it.

| Service | On the lab |
|---|---|
| UI | Done: Flux wiring, Traefik route |
| Preferences | Done: its Postgres, Secrets, network rules, Flux wiring |
| Auth | Its own Postgres; Secrets, including Google OAuth credentials and the consent screen (no email is set up for the domain, so use an existing mailbox for the support and developer contacts); network rules, including Preferences reaching it; Flux wiring |
| Patterns | Its own MongoDB (the official image runs on the Pi 5's arm64 CPUs; versions 7 and 8 were tested); Secrets; network rules; Flux wiring |

The dependency runs one way: this repository may refer to Crossly, but the Crossly repositories must never mention this lab, its domain or its hardware.

## State

Confirmed 2026-12-04: the UI (2 replicas) and Preferences (2 replicas) run in `crossly`, both delivered by Flux, with Preferences' Postgres (1 replica, 1 GiB volume) beside them. `https://crossly.bozov-lab.com` serves the UI, and `/api/v1/preferences` answers 401 without a session and 503 with one, because Auth is not deployed yet. Other pods in the namespace cannot reach Preferences or its Postgres. Progress by slice is tracked in the Crossly repository (`PLAN.md`) and on the project board `textyly/projects/1`, not here.

## Checking

```
ssh control "kubectl -n crossly get pods,svc,ingress,resourcequota"
curl -I https://crossly.bozov-lab.com/
```

The cluster is powered off between sessions; if it does not answer, the state above is unverified (see `docs/cluster.md`).

## Reading a secret

The user may ask an AI agent for a secret value. Read it only when the user asks for that value, show it only in the reply to the user, and never write it to a file, a commit, a log or another service. The permission check may ask the user to approve the command first.

```
ssh control "kubectl -n crossly get secret <secret> -o jsonpath='{.data.<KEY>}' | base64 -d"
```

The Secrets and their keys are listed under Wiring above.

## Connecting to a database from Windows

Databases are not reachable from outside the cluster. Open an SSH tunnel through `control` and keep it running (a port-forward enters the pod directly, so the network rules do not block it):

```
ssh -L 15432:localhost:15432 control "kubectl -n crossly port-forward pod/crossly-preferences-postgres-0 15432:5432"
```

Then connect any Postgres client to `localhost:15432`, database `preferences`, user `preferences`, with the password `PREFERENCES_PASSWORD` from the Secret `crossly-preferences-postgres`.
