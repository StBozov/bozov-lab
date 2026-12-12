# The bozov-lab cluster

## The idea

A home Kubernetes (k3s) lab on 4 Raspberry Pi 5 nodes, built to learn Linux and Kubernetes hands-on and to host personal projects. It runs on its own router, is powered on only when needed, and is reachable from the internet only through a Cloudflare Tunnel.

## Structure

```
cluster/     what every app relies on: this overview, and one folder per platform part
apps/        the projects hosted on the cluster, one folder per app and per component
```

Each folder's `README.md` documents it, and its manifests sit next to it.

| Platform part | What it does | How it is installed |
|---|---|---|
| [`longhorn/`](longhorn/README.md) | Replicated storage on the workers' NVMe drives | Helm |
| [`headlamp/`](headlamp/README.md) | Web UI for the cluster | Helm |
| [`traefik/`](traefik/README.md) | Ingress: routes hostnames and paths to services | Bundled with k3s, tuned here |
| [`flux-system/`](flux-system/README.md) | GitOps: applies what each product publishes | Manifests here |
| [`cloudflare-tunnel/`](cloudflare-tunnel/README.md) | Public access to `bozov-lab.com` | Manifests here |
| [`tunnel-test/`](tunnel-test/README.md) | Placeholder page that proves the public path works | Manifests here |

**How a request arrives:** Cloudflare, then the tunnel (`cloudflared`), then Traefik, then the app's Service.

**How a change arrives:** a merge in a product repository publishes images and manifests, and Flux applies them. Everything else in this repository is applied by hand with `kubectl apply -k`.

Hosting a new app: [`apps/README.md`](../apps/README.md).

## Hardware and network

4x Raspberry Pi 5 (aarch64). The router is dedicated to the lab, with no inbound ports open. The repository is public, and the LAN addresses below are included on purpose.

| Role | SSH alias | Hostname | LAN IP (fixed) | MAC (eth0) | RAM | Boot disk | Extra disk | OS |
|---|---|---|---|---|---|---|---|---|
| control-plane | `control` | pi5.local | 192.168.0.133 | `2c:cf:67:75:ef:d4` | 8GB | 256GB SD | none | Ubuntu 25.04 ⚠️ |
| worker | `worker1` | pi5-node-1.local | 192.168.0.72 | `88:a2:9e:04:41:93` | 16GB | 64GB SD | 512GB NVMe | Ubuntu 24.04 LTS |
| worker | `worker2` | pi5-node-2.local | 192.168.0.237 | `88:a2:9e:04:42:e9` | 16GB | 64GB SD | 512GB NVMe | Ubuntu 24.04 LTS |
| worker | `worker3` | pi5-node-3.local | 192.168.0.37 | `88:a2:9e:23:d6:7a` | 16GB | 64GB SD | 512GB NVMe | Ubuntu 24.04 LTS |

⚠️ **Action needed**: `control`'s Ubuntu 25.04 has been unsupported since 2026-01-15 and gets no security patches. Reflash to 24.04 LTS or upgrade.

The IPs are DHCP reservations by MAC on the TP-Link router (Address Reservation page).

**Time**: the time server the router hands out over DHCP does not answer the nodes, so each node has `/etc/systemd/timesyncd.conf.d/ntp.conf` with `NTP=ntp.ubuntu.com`. Add it to any new or rebuilt node. Check with `timedatectl show -p NTPSynchronized`.

## How to connect

Passwordless SSH (ed25519 key) and passwordless sudo for user `stbozov` on all nodes. The private key lives only on the administering Windows machine, never in this repository. `~/.ssh/config` there defines the aliases above. The `.local` names resolve only from the lab network.

`.claude/settings.json` allows `ssh control/worker1/worker2/worker3 *` without permission prompts. Reading secret files such as the k3s node-token stays blocked, so the user retrieves those by hand.

## Architecture

- **Control plane** (`control`): only the k3s server. It is tainted `node-role.kubernetes.io/control-plane:NoSchedule`, so no apps run there.
- **Workers**: run all workloads, about 48 GB of RAM together.
- **Networking**: k3s defaults (Flannel, Traefik).
- **k3s**: v1.36.5+k3s1. Kubeconfig at `/etc/rancher/k3s/k3s.yaml` on `control` (mode 644, readable without sudo).
- **Known limitation**: there is one control-plane node. While it is down nothing is rescheduled, and CoreDNS, which runs on it, is unavailable, so anything that needs internal DNS fails.

## Power management

The lab is in the user's home and does not run 24/7.

- **Off**: `ssh <alias> "sudo poweroff"` on all 4 nodes, in parallel.
- **On**: by hand only. The Pi 5 has no Wake-on-LAN. Smart plugs with a local API would close this gap and are not set up.
- **Order**: `control` first (30 to 60 seconds), then the workers together.

## Rebuilding from the repository

1. Flash each node, set its DHCP reservation, the time fix above, SSH and sudo.
2. Mount the NVMe drives at `/mnt/nvme` on each worker.
3. Install k3s. `/etc/rancher/k3s/config.yaml` on `control` contains only `disable: [local-storage]` (see [`longhorn/`](longhorn/README.md)).
4. Install the parts in this order, following each README: `longhorn`, `headlamp`, `traefik`, `flux-system`, `cloudflare-tunnel`, `tunnel-test`.
5. Apply each app from `apps/`, after creating its Secrets.

## Decisions

- The repository is public, and the LAN layout disclosure was accepted.
- AI assistants push with Git Credential Manager and never handle a token.
- `.github/workflows/` is reserved for automation that must not depend on the lab being on. Nothing needs it yet.
