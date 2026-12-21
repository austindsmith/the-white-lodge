# Terraform

`just tf-plan MODULE` plans one module. There is no root-level apply: provider
configuration is independent and some modules configure applications that need
to be running already.

| Module | Scope |
| --- | --- |
| `netcup` | Existing server inventory and SSH keys; not an OS/server installer |
| `vpn` | UniFi/WireGuard configuration |
| `cloudflare` | DNS, Access and related Cloudflare resources |
| `media` | Settings for running arr applications |
| `home-assistant-access` | Two exact-host Access exceptions for native HA login; separate state |
| `offsite-backups` | Opt-in private B2 bucket and scoped backup key; no upload jobs |

All active backend blocks in this checkout use local state under `.tfstate/`.
The VPN module currently uses the historical `.tfstate/unifi/` path. The
commented S3 block in `netcup` is not an active remote backend. Verify the actual
owning state before importing or migrating anything. Never upload raw state or
plan output to the docs site.

The generated deployment reference includes provider/resource inventory without
provider credentials, attribute values, or state. Run `just docs` after changing
the declarations.
