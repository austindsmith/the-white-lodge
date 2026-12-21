---
title: Making changes without babysitting the cluster
description: Where Terraform, Ansible, and Flux each fit.
---

The useful split is pretty simple: Terraform deals with providers, Ansible gets
the machines ready, and Flux keeps the cluster in line with Git. If an app needs
a manual `kubectl apply` every time the server restarts, something is missing
from that chain.

## Before changing anything

Run these from the repository root:

```bash
just validate
just docs-check
just doctor
```

`validate` renders every production path referenced by Flux, including the nested
ones, and checks the dependency graph. It doesn't decrypt secrets, talk to the
cluster, or render Helm charts. `doctor` reads the live cluster and writes a local
health report; a nonzero exit means something needs attention or couldn't be
checked. Generated reference docs describe declarations, not live health.

For Helm changes, pull the exact chart version used by the HelmRelease and render
it with the proposed values. Charts accept some unknown keys without an error.
A value that looks right in YAML can still do absolutely nothing.

## Bringing up a host

1. Check the Terraform module's scope and backend before planning it. The VPS
   module currently reads an existing server and manages SSH keys; it doesn't
   install the server or provision its operating system.
2. Run `just ansible-deps`, then `just ansible-check`. The inventory uses
   1Password lookups, so the CLI/session or service credentials need to work first.
3. Review `ansible-playbook playbooks/site.yml --list-hosts` from `ansible/`.
   For a new server, the WAN connection option may be needed before WireGuard exists.
4. Run the Ansible playbook for the intended host. Confirm the local kubeconfig
   points to the new cluster before the Flux bootstrap stage.
5. Verify External Secrets, the core controllers, storage/networking, databases,
   then applications. Flux dependencies should express those gates.

The bootstrap scripts accept `KUBE_CONTEXT`, `FLUX_GIT_URL`,
`FLUX_SSH_KEY_FILE`, and `SOPS_AGE_KEY_FILE`. The namespace step is safe to repeat;
the key step updates the named secret without printing its contents.

This is still a bootstrap workflow, not a tested bare-metal disaster recovery
button. Provider resources, the host OS, secret access, kubeconfig retrieval,
database restores, and application onboarding are separate checkpoints.

## Adding an app

Keep the HelmRelease or workload, its service/route, storage, and secrets together.
Reuse a chart when it makes the app easier to understand. Don't build a universal
template that hides the database, health checks, and persistence choices.

The production overlay is the enable/disable list. A directory under `base/`
doesn't mean that app is deployed. Declare resource requests, use a startup probe
for slow initial setup, and check the service selector and port before opening
the route. Add a portal entry only after the app has a useful page to open.

## Splitting an existing Flux group

One Kustomization waiting for every application can make an unrelated failure
look like a cluster-wide problem. Per-app Kustomizations are a better destination,
but moving existing resources needs a deliberate ownership handoff:

1. Set the old Kustomization's `prune` to `false`, push that change, and confirm
   the live object has it.
2. In a separate change, stop rendering the moved resources from the old path.
   Reconcile and check its inventory no longer contains them.
3. Add the new app Kustomization, with the same resource names and namespaces,
   and reconcile it. Check its inventory and application readiness.
4. Restore pruning on the old group only after checking that handoff.

Keep storage and namespaces out of an application's casual removal path. Even
when a database has a retain policy, deleting a PVC can delete its volume.

## Semaphore's job

Use Semaphore for repeatable Ansible jobs: a host health check, package maintenance
in a maintenance window, or a restore drill against a disposable target. Use
read-only templates first. Flux should continue to deploy applications; a second
deployment scheduler makes drift harder to explain.

## Host access and capacity

The firewall playbooks now share one policy. Bootstrap opens the Kubernetes API
while k3s is being installed; the final hardening play verifies WireGuard access
and moves the controller's kubeconfig to that private endpoint before closing the
public API. SSH, web traffic, Plex's direct port and WireGuard stay allowed.
Outbound traffic stays available for Plex and other services.

For an existing host, run `ansible-playbook playbooks/harden.yml` from `ansible/`.
It saves the selected kubeconfig and the previous firewall configuration. A timed
rollback restores the previous firewall state unless the API, SSH, web and Plex
checks pass. Keep another SSH session open while doing network maintenance.
When the authentication domain changes, update both Headlamp and the API server's
OIDC issuer. `playbooks/oidc.yml` verifies the new discovery document and repairs
the issuer in an existing k3s service. A working Authentik redirect alone doesn't
prove Kubernetes will accept the resulting login.

Private API access needs the home VPN or an SSH tunnel; don't disable certificate
verification to make a tunnel work.

`playbooks/capacity.yml` sets the single-node pod limit to 200. The node has a /24
pod allocation, so that limit has a guardrail below the available addresses. It
restarts k3s only when the configuration changes. More pod slots don't create more
CPU or RAM: keep checking actual use and requests before adding a busy service.

## Education demos

The Ed-Fi demo uses the official ODS/API sandbox images with separate PostgreSQL
volumes for the admin database and sample ODS databases. It doesn't reuse an
application or lakehouse database. Sandbox Admin, Swagger and the API share one
origin under `/admin`, `/docs` and `/api`, protected by the operations Authentik
policy. Credentials come from External Secrets. Sandbox data is fictional; keep
real student records out of this environment.

Swagger users supply the populated sandbox client key and secret. For scripts,
use an authenticated tunnel to the internal API service, or explicitly configure
service authentication at the access gateway. A browser's Authentik session isn't
an OAuth client credential.

Generate is a separate application. Its supported initial installation restores
a versioned database backup; an empty SQL Server database isn't enough. The old
schema reconstruction script is experimental and disabled by default. It now
fails on unresolved scripts and doesn't stamp a release version onto a partial
schema. The recurring sample-data job is suspended. Restore the official release
backup and verify the application before running a one-time seed.

Reference: [Generate installation](https://center-for-the-integration-of-id.gitbook.io/generate-documentation/developer-guides/installation).
