---
title: Backups I can actually recover from
description: Separate volume backups, database recovery, and VM recovery.
---

A green backup job is a good start. The part that matters is getting a useful
application back onto a different volume or machine.

## What each layer covers

| Layer | Useful for | Doesn't replace |
| --- | --- | --- |
| Git and encrypted secrets | Rebuilding declarations | Application data or the decryption key |
| Longhorn volume backup | Restoring a volume from its backup target | PostgreSQL point-in-time recovery or a VM backup |
| Longhorn system backup | Longhorn metadata and configuration | Independent volume backups |
| PostgreSQL base backups and WAL | Recovering a database consistently | Uploaded files outside PostgreSQL |
| Proxmox Backup Server | VM and container recovery | Testing the applications after the VM starts |
| Offsite copy | Losing the primary site or NAS | Retention, credentials, and a restore test |

Three database instances on one physical server share the same failure domain.
They can survive a pod failure; they can't survive losing that machine. Likewise,
a NAS reachable through a VPN is a separate backup destination, but its existence
doesn't prove an offsite copy or Proxmox backup job is configured.

## Longhorn checks

`just doctor` reports the last recorded volume backup and whether the target is
available. Review missing and old backups individually. A detached or unused
volume may still hold the only copy of something useful.

The `longhorn-backup` storage class selects the `volume-backups` job group.
That group has a daily job retaining seven backups, with concurrency limited to
one. Existing volumes using other storage classes don't join that group just
because the class exists. Review their RecurringJob labels in Longhorn before
adding them. Don't bulk-enroll media libraries or lakehouse scratch data.

The weekly system backup uses `volume-backup-policy: disabled`. It saves the
system metadata without starting unexpected volume uploads. Its volume recovery
depends on the separate daily jobs. Schedules use the controller's timezone;
check the actual run timestamps before assuming local time.

## A small restore drill

1. Pick one small, backed-up app volume. Record the backup ID, creation time,
   expected files, application version, and database dependency in local notes.
2. Restore that backup in Longhorn **as a new volume**. Leave the original PVC
   and the running app alone.
3. Create a separate PV/PVC for the restored volume using Longhorn's restore
   workflow. Match its size, filesystem, and access mode.
4. Mount the restored claim in a disposable pod. Check files and ownership. For
   a real application test, use an isolated app instance and restored database;
   disable outbound jobs, downloads, email, and webhooks on the test instance.
5. Record how long it took and what was missing. Remove only the disposable
   resources after checking their identities and reclaim policies.

During a real recovery, pause reconciliation for the affected app while swapping
claims or restoring its database. Restore into new resources first. Check the
application, then put the chosen claim and recovery settings back into Git and
resume Flux. A storage snapshot of a live database isn't automatically an
application-consistent database backup.

## Offsite without an accidental upload marathon

Start with an encrypted backup of a small configuration directory and a restore
into a temporary directory. Set a documented size estimate, retention policy, and
account alerts before increasing scope. Use a private bucket and credentials
limited to that bucket. Keep the recovery key somewhere independent of the
machine being backed up.

Don't add an age-based bucket deletion rule to a deduplicated backup repository:
old chunks may still belong to a current restore point. Let the backup tool manage
its repository retention. Account alerts also aren't a hard storage spending cap.
The Terraform offsite module is opt-in and doesn't schedule any uploads.

References: [Longhorn recurring jobs](https://longhorn.io/docs/latest/snapshots-and-backups/scheduling-backups-and-snapshots/),
[Longhorn restore](https://longhorn.io/docs/latest/snapshots-and-backups/backup-and-restore/restore-statefulset/),
[CloudNativePG recovery](https://cloudnative-pg.io/documentation/current/recovery/),
[Proxmox Backup Server](https://pbs.proxmox.com/docs/).
