# Headlamp

Web UI for the cluster, the successor of the archived Kubernetes Dashboard.

## Install

Helm release `my-headlamp`, namespace `kube-system`, chart `headlamp` 0.46.0 from `https://kubernetes-sigs.github.io/headlamp/`, with no custom values. It is bound to `cluster-admin`.

The Service is a NodePort on 30519, set outside Helm. After any `helm upgrade`, check it and set it again if it reverted.

## Operate

UI: `http://192.168.0.133:30519` (any node's IP works). It asks for a token:

```
ssh control "kubectl create token my-headlamp -n kube-system --duration=8760h"
```

The browser remembers the token until it expires or storage is cleared. Never commit it.

```
ssh control "kubectl get pods,svc -n kube-system | grep headlamp"
```
