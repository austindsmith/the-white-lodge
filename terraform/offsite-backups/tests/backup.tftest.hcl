mock_provider "b2" {}

run "disabled_by_default" {
  command = plan
  assert {
    condition     = length(b2_bucket.offsite) == 0 && length(b2_application_key.backup) == 0
    error_message = "Offsite resources must require an explicit bucket name."
  }
}

run "private_scoped_backup" {
  command = plan
  variables {
    bucket_name = "lodge-backup-test"
  }
  assert {
    condition     = b2_bucket.offsite[0].bucket_type == "allPrivate"
    error_message = "Backup data must never be placed in a public bucket."
  }
  assert {
    condition     = length(b2_application_key.backup[0].bucket_ids) == 1
    error_message = "The backup key must be restricted to the backup bucket."
  }
  assert {
    condition     = !contains(b2_application_key.backup[0].capabilities, "deleteBuckets")
    error_message = "Backup clients must not be allowed to delete the bucket."
  }
}
