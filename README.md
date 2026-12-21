# The White Lodge

Terraform for provider resources, Ansible for host setup, and Flux for Kubernetes.
Start with the root `justfile`; the default command only lists available tasks.

```bash
just validate       # Render active production paths and check database generation
just doctor         # Read live health into an ignored local report
just databases      # Generate CNPG provisioning from app-owned declarations
just docs           # Regenerate the publishable deployment inventory
just docs-check     # Detect stale generated docs
just test           # Check the generators and publication boundary
just docs-export    # Copy the five publishable pages into the sibling Astro repo
```

Tooling needs Python 3.11+, uv, Kustomize, and just. Live checks also need kubectl
and a working kubeconfig; status/reconciliation commands need Flux. `uv.lock`
pins the Python dependencies. CI validates manifests, generated docs, and the
opt-in offsite module without cluster or provider credentials.

The [change workflow](docs/runbooks/change-workflow.md) explains the bootstrap
sequence and safe Flux ownership handoffs. See [database provisioning](docs/reference/app-databases.md),
[recovery](docs/runbooks/backup-and-restore.md), and
[Home Assistant](docs/runbooks/home-assistant.md). The
[deployment inventory](docs/reference/deployment-inventory.md) is generated from IaC.

The production enable lists live under `kubernetes/*/overlays/production/`.
An available base isn't necessarily deployed. Terraform modules are independent;
read [their scope and state notes](terraform/README.md) before running a plan.
A Terraform/Ansible run is not yet a tested full recovery of application data.

Publishable pages are ordinary Markdown with Starlight frontmatter. Export them
to the docs repo, build that site, and review before pushing. Host-specific
operating notes, health reports, and the AI handoff live in gitignored `.local/`
and `AGENTS.md`; they aren't part of the public export.
