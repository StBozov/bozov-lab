# Cluster metrics

A second, single-pod OpenTelemetry Collector that reads CPU, memory, disk and network use of nodes, pods and containers from each node's kubelet, and the state of deployments and pods from the Kubernetes API. It sends them to the [main Collector](../collector/README.md). Shared wiring: [`../README.md`](../README.md).

## Files

- `config.yaml`: what is read and how often. A change restarts the pod.
- `deployment.yaml`: one replica, replaced rather than doubled on an update, so nothing is counted twice.
- `serviceaccount.yaml`, `rbac.yaml`: read-only access to the cluster. No Secrets or ConfigMaps.
- `networkpolicy.yaml`: the allowed flows.

## Network

- To the Kubernetes API, and to the kubelet on port 10250 of every node.
- To the Collector on port 4318.
- Nothing may reach it.

## Data and secrets

Stores nothing and uses no Secret, only its ServiceAccount token.

## Operate

```
ssh control "kubectl -n observability logs deploy/observability-cluster-metrics --tail=30"
```

## Backup and restore

None.

## Traps

- The network rule names the lab's subnet. A new node address range needs it changed.
