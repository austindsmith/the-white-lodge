# Ansible

Run from this directory so `ansible.cfg` resolves the inventory, roles and
collections consistently. The inventory reads credentials from 1Password; load
the existing direnv environment first when running from a noninteractive shell.
Don't print the resulting environment.

```bash
ansible-galaxy install -r requirements.yml
ansible-playbook playbooks/site.yml --syntax-check
ansible-playbook playbooks/site.yml --list-hosts
ansible-playbook playbooks/health.yml
```

`site.yml` runs WireGuard, firewall and Kubernetes preparation/bootstrap. The
inventory normally selects the tunnel address. `-e use_wan=true` selects the
public address when the tunnel isn't available yet. Read the host list before a
run; use `--limit` only after checking whether the localhost bootstrap plays
should also run.

Root filesystem expansion is disabled by default. To opt in, set
`kubernetes_grow_root_partition`, `kubernetes_root_disk`, and
`kubernetes_root_partition` for the actual machine. The current resize task is
for XFS and refuses a different root filesystem.

Flux's bootstrap scripts accept `KUBE_CONTEXT`, `FLUX_GIT_URL`,
`FLUX_SSH_KEY_FILE` and `SOPS_AGE_KEY_FILE`. They check the selected context and
fail if required key files are unreadable. Don't run them against a disposable
cluster while using a production context name.

Use the [change workflow](../docs/runbooks/change-workflow.md) for the layer order
and remaining recovery prerequisites. The read-only `health.yml` is also a useful
first Semaphore template; deploying Kubernetes apps remains Flux's job.

`playbooks/harden.yml` verifies private API access, backs up the controller's
kubeconfig, and closes public management/storage ports while preserving SSH,
WireGuard, HTTP(S), Plex and outbound traffic. Its timed rollback remains armed
until connectivity checks pass. `site.yml` uses the same firewall role during
bootstrap, then runs hardening at the end.

`playbooks/capacity.yml` raises the single-node pod limit to 200, within its /24
pod allocation, and restarts k3s when that setting changes.
