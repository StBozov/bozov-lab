# Longhorn

Replicated storage that pools the three workers' NVMe drives at `/mnt/nvme/longhorn` (not the SD cards).

## Install

Helm release `longhorn`, namespace `longhorn-system`, chart `longhorn` 1.13.0 from `https://charts.longhorn.io`, with the values in [`values.yaml`](values.yaml).

## How it is configured

- `longhorn` is the **only default StorageClass**. k3s's own `local-path` addon is disabled with `disable: [local-storage]` in `/etc/rancher/k3s/config.yaml` on `control`. Unsetting its default flag does not stick, because k3s regenerates the addon on every restart.
- 2 replicas per volume, so any one worker can fail.
- **About 490 GB usable.** 3 × 512 GB is about 1.37 TiB raw. Longhorn holds back about 140 GB per node, and every volume is stored twice. Past this, Longhorn starts refusing new replicas.

## Operate

UI: `http://192.168.0.133:30219` (any node's IP works). It has **no login**, which is accepted on the private LAN.

```
ssh control "kubectl get pods -n longhorn-system -o wide; kubectl get sc; kubectl get pvc -A"
ssh control "helm status longhorn -n longhorn-system --kubeconfig /etc/rancher/k3s/k3s.yaml"
```

After a cold start some Longhorn pods may restart for a short while. That is expected.
