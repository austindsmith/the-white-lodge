# Kubernetes

Flux watches `clusters/production`. The root declares the reconciliation groups;
`*/overlays/production/kustomization.yaml` files select the active resources.
Directories under `base/` are available definitions, not an inventory of running
applications.

From the repository root:

```bash
just validate
just status
just doctor
just reconcile apps
```

Validate before pushing, then reconcile the group whose Git change was pushed.
`doctor` writes a gitignored report of node/Flux readiness, unhealthy pods and
Longhorn backup freshness. A Ready HelmRelease alone doesn't prove that a book
import, download, login refresh or notification works.

Start with the generated [deployment inventory](../docs/reference/deployment-inventory.md).
The [change workflow](../docs/runbooks/change-workflow.md) covers dependencies,
adding an app and moving existing resources between Flux owners without pruning
away live data. Database provisioning is generated from declarations beside apps;
see [app databases](../docs/reference/app-databases.md).

Local cluster experiments can use the older `local` recipe in this directory.
Production work uses Flux; the `server` recipe now takes a Flux Kustomization
name rather than applying a staging build or forcing field conflicts.

Recovery and home automation have their own guides:
[backup and restore](../docs/runbooks/backup-and-restore.md) and
[Home Assistant](../docs/runbooks/home-assistant.md). Don't force-delete namespaces
or finalizers as a routine way to fix storage or Helm reconciliation.
