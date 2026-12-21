# Home Assistant app access

The Companion app authenticates with Home Assistant's own OAuth flow. A browser
login at Cloudflare Access can block discovery, token refresh and WebSockets.
This module gives only the two Home Assistant hostnames a more specific Access
application that passes requests to Home Assistant's native authentication.
Cloudflare still proxies the hostnames through the existing tunnel. This module
doesn't change the wildcard policy, other applications, DNS, or firewall ports.

Before applying, verify that onboarding is complete, an active owner exists,
and unauthenticated `/api/` requests return 401. Use a strong Home Assistant
password and enable MFA in the user's Security profile.

Provide `CLOUDFLARE_API_TOKEN` and `TF_VAR_account_id` through the secret manager,
then run `terraform init`, `terraform test`, and review `terraform plan`.
The separate local backend owns only these two Access applications. Keep a private
backup of that state; don't apply the broader Cloudflare module to adopt them.
Deleting these applications restores the wildcard's browser gate.
