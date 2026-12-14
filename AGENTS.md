# bozov-lab

Home Kubernetes (k3s) lab on 4 Raspberry Pi 5 nodes. The idea and the layout are in [`cluster/README.md`](cluster/README.md). This file is the entry point for any AI assistant: **read it first in any new session**.

**Never commit secrets** (private keys, tokens, passwords). Document that access exists and how — never the credential material itself.

## Where to look

Read what matches the task, not everything. Before changing anything in a folder under `apps/` or `cluster/`, read its `README.md` and, for an app's component, the app's `README.md` too.

| Task | Read |
|---|---|
| Which apps and components exist, names, hostnames, resource budget | [`apps/registry.md`](apps/registry.md) |
| Add or change an app or a component, and how to document it | [`apps/README.md`](apps/README.md) |
| Crossly on this cluster | [`apps/crossly/README.md`](apps/crossly/README.md) |
| **Any question about what the apps or the cluster did**: errors, slowness, logs, traces, metrics | [`apps/observability/query-gateway/README.md`](apps/observability/query-gateway/README.md) |
| Changing how telemetry works | [`apps/observability/README.md`](apps/observability/README.md) |
| Signing in to OpenObserve (`observe.bozov-lab.com`) | [`apps/observability/openobserve/README.md`](apps/observability/openobserve/README.md) |
| Hardware, network, SSH, power management, rebuilding | [`cluster/README.md`](cluster/README.md) |
| Storage, cluster UI, ingress | `cluster/longhorn`, `cluster/headlamp`, `cluster/traefik` |
| Public access, Cloudflare Tunnel, adding a route | [`cluster/cloudflare-tunnel/README.md`](cluster/cloudflare-tunnel/README.md) |
| Flux install or upgrade | [`cluster/flux-system/README.md`](cluster/flux-system/README.md). Never read `flux-install.yaml` there (generated, 155 KB) |

Add a row here when you add an app.

## Rules

**Git workflow**: this is a personal repository (`StBozov/bozov-lab`, default branch `main`). Commit and push **straight to `main`** — no branches, no pull requests. Never commit or push without first showing the user what will go in (docs, manifests and scripts alike) and getting an explicit "yes" for that commit. Keep docs up to date on every major change; minor in-progress edits need no round-trip, but the final version going to git does. Keep the existing git identity (`stbozov`).

**Keep docs lean**: each one should stay as small as token budget allows *without* dropping anything that's actually useful — the test is "is this a durable fact about current state/config/how-to," not "is this interesting." Record what's true now and how things are configured and operated — never a log of what was tested, when, or how it was verified. If one accumulates that kind of history, strip it on the next major edit.

**State**: what the docs say about the cluster is what was last confirmed, not a live reading. The live cluster is the source of truth: check it yourself with `ssh control "kubectl ..."` and `curl` before relying on or reporting it. If the lab is unreachable, nothing can be confirmed: report the state as "as last recorded, unverified", do not guess or act as if it were current, and do not treat the silence as a fault, since the lab is off between sessions. Update the "last confirmed" line in `apps/registry.md` whenever you check.

**Secrets on request**: the user may ask for a secret value. Read it only when the user asks for that value, show it only in the reply to the user, and never write it to a file, a commit, a log or another service. The permission check may ask the user to approve the command first.

```
ssh control "kubectl -n <namespace> get secret <secret> -o jsonpath='{.data.<KEY>}' | base64 -d"
```

The names and keys are listed in the component's `README.md`.

**Comments**: avoid them, in manifests, scripts and any code. Make the file explain itself with clear names, small steps and one concern per object. Add a comment only where the logic is genuinely hard to reason about (a non-obvious constraint, a workaround, a surprising reason), and say *why*, never *what*. Put the rationale for a decision in the relevant doc, not in the file.

## Always-relevant reminders

- 💤 The cluster is intentionally powered off between sessions (home lab, not meant to run 24/7) — if SSH/kubectl aren't responding, check `cluster/README.md` → Power management before assuming something's broken.
- ⚠️ `control`'s OS (Ubuntu 25.04) has been EOL/unsupported since 2026-01-15 — outstanding action item, see `cluster/README.md`.
- User is a developer, new to Linux and Kubernetes specifically — explain steps in plain language, don't assume prior sysadmin/k8s knowledge. "Why does this work" questions are worth answering thoroughly.
- Run independent node operations in parallel. Add tooling only when an actual need arises.
