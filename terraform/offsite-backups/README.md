# Offsite backups

This module provisions nothing until `bucket_name` is set. It does not upload
files, configure Longhorn, or prove that Proxmox backups exist.

Authenticate through `B2_APPLICATION_KEY_ID` and `B2_APPLICATION_KEY`, then run:

```bash
terraform init
terraform validate
terraform test
terraform plan -var=bucket_name=YOUR-GLOBALLY-UNIQUE-BUCKET
```

Review the plan before applying. The bucket is private and protected against
Terraform destruction; the client key is limited to that bucket. The client can
delete files so a backup tool can prune its own repository. No bucket lifecycle
rules delete old chunks behind the backup tool's back.

The generated application key is sensitive and is stored in Terraform state.
Transfer it directly to the secret manager used by the backup client. Keep state
and recovery keys out of Git and the public docs. Don't copy a sensitive output
into a shell command or a chat message.

Start with a small encrypted configuration backup, restore it into a temporary
directory, and record the size and recovery time locally. Configure account
alerts before adding more. Alerts aren't a hard storage cap. Bulk media uploads,
NAS replication, database backup schedules and PBS setup remain separate work.

See [the recovery runbook](../../docs/runbooks/backup-and-restore.md).
