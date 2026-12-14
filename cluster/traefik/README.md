# Traefik

The ingress controller bundled with k3s (releases `traefik` and `traefik-crd`, chart 40.1.5). It routes each hostname and path to an app's Service, using the app's Ingress.

`helmchartconfig.yaml` adds our settings on top of what k3s generates: 2 replicas on different nodes, resource requests and a PodDisruptionBudget. It survives k3s restarts. It also sends a trace of every request and its own metrics to the [telemetry Collector](../../apps/observability/README.md). A single route opts out with the annotation `traefik.ingress.kubernetes.io/router.observability.tracing: "false"`. Apply with `kubectl apply -k cluster/traefik`.

## Operate

```
ssh control "kubectl -n kube-system get deploy traefik; kubectl get ingress -A"
ssh control "kubectl -n kube-system logs deploy/traefik --tail=30"
```
