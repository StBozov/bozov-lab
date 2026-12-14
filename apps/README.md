# Deploying an app on the lab

Several apps share this cluster. These rules keep them apart. Before choosing a name, hostname or quota, read [`registry.md`](registry.md); update it in the same commit that changes an app.

## Rules

| Shared thing | Rule |
|---|---|
| Namespace | One per app, named after it. Everything the app owns lives there |
| Resource names | Prefix with the app name (`crossly-ui`), so names stay unique |
| CPU, memory, pods | A ResourceQuota and a LimitRange in the namespace, sized from the budget in the registry. Never deploy an app without them. A quota makes Kubernetes reject any container that declares no CPU or memory, so the LimitRange supplies defaults and a per-container maximum |
| Storage | PVCs use the default Longhorn class (no `storageClassName`). The namespace quota caps the total (`requests.storage`) |
| Public hostname | `<app>.bozov-lab.com`, one route per hostname, listed in the registry. The route is made in the Cloudflare dashboard and points at the ingress controller, `http://traefik.kube-system.svc.cluster.local:80`; the app's own Ingress matches the hostname (see [`cluster/cloudflare-tunnel`](../cluster/cloudflare-tunnel/README.md)). The older `test` route points straight at its Service and predates this standard |
| Ports | No NodePorts for apps: a ClusterIP Service plus an Ingress. (30219 Longhorn and 30519 Headlamp are taken) |
| Network | Default-deny NetworkPolicy for **both ingress and egress** in the namespace, then allow only what the app needs: the ingress controller (Traefik, in `kube-system`) reaching its pods, **DNS (CoreDNS in `kube-system`, port 53 over UDP and TCP) — without it nothing resolves**, traffic between the app's own pods (for example a service and its own database, allowed in both directions and nothing wider), and any outside service it must call |
| Secrets | Created with `kubectl` in the app's namespace and never committed. Document names and keys, not values |
| Databases | Lab-owned, in the app's namespace, applied by hand from `apps/<app>/`, never through Flux: pruning could delete a database and its data. One database server per service; the service owns everything inside it |
| GitOps (Flux) | In the app's namespace: one `OCIRepository` and one `Kustomization` (with `serviceAccountName: flux-apply`) per published manifest artifact, so one pair per service, and a ServiceAccount, Role and RoleBinding all named `flux-apply`. The Role grants only the kinds the app deploys, plus read-only `replicasets` (Flux needs it to judge a Deployment healthy). It never grants Secrets, Pods, quotas, limit ranges, NetworkPolicies or RBAC, so the product repository cannot loosen its own fencing. Add a kind to the Role only when a slice needs it. Never one object that applies several apps |
| Files in this repo | An app edits only `apps/<app>/` and its own registry row |

## Adding an app

1. Choose the name. Check the registry for the namespace, hostname and ports.
2. Add the app's row with its intended quota, and check that the budget still fits.
3. Create `apps/<app>/` with `namespace.yaml` (label `app.kubernetes.io/part-of: <app>`), `resourcequota.yaml`, `limitrange.yaml`, `networkpolicy.yaml` (default-deny and DNS) and the shared Flux permissions (`serviceaccount.yaml`, `role.yaml`, `rolebinding.yaml`). Give each service its own folder `apps/<app>/<service>/` with a `kustomization.yaml`, its `networkpolicy.yaml`, `ocirepository.yaml`, `flux-kustomization.yaml` and, if it has one, its database. List the files and the service folders in `apps/<app>/kustomization.yaml` and apply that by hand.
4. Show the rendered manifests and a server-side dry run (`kubectl apply --dry-run=server`) before applying anything live.
5. Apply, confirm the pods are Ready, and check the namespace events for warnings. Then prove the network policy really enforces: a pod that is not allowed must fail to reach the app, since a policy that is not enforced looks the same as one that is. Test with pods that have been running for at least 20 seconds, because the policy controller programs a new pod's firewall a moment after it starts, and until then it can reach anything. Include a control in a namespace without policies, so a blocked request means the policy and not a broken network.
6. Add the Cloudflare route, and verify it with `curl -I https://<hostname>/`. If the app sends telemetry, follow [`observability/README.md`](observability/README.md).
7. Write the `README.md` files (see "Documenting an app") and add a row for the app to the table in `AGENTS.md`.
8. Commit following the git workflow in `AGENTS.md`.

## Documenting an app

A component is one service together with its own database. Documentation sits next to the manifests and changes in the same commit.

`apps/<app>/README.md`: what the app is, where its product knowledge lives, a table of its components linking to their READMEs, and what they share (namespace, hostname, routing, delivery, secrets policy).

`apps/<app>/<component>/README.md`, with these headings. Keep every heading and write "None" where it does not apply:

| Heading | Holds |
|---|---|
| Files | Each manifest and what it is for |
| Network | What may reach the component and what it may reach |
| Data and secrets | What it stores; Secret names and keys, never values |
| Operate | Commands to check it, read its logs and connect to it |
| Backup and restore | How, or plainly that there is none |
| Traps | What has surprised or would surprise the next person |

Do not repeat what the manifests already say (versions, replicas, resource numbers) or record live state: give the command that shows it.

## Product knowledge stays with the product

An app's own facts (what it consists of, its images and settings, its delivery plan) belong in the app's repository. The files here hold only what is specific to this cluster and point to the product's documentation instead of copying it.
