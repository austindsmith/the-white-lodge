terraform {
  backend "local" { path = "../../.tfstate/offsite-backups/terraform.tfstate" }
  required_version = ">= 1.7"
  required_providers {
    b2 = {
      source  = "Backblaze/b2"
      version = "0.13.0"
    }
  }
}

# Authentication uses B2_APPLICATION_KEY_ID and B2_APPLICATION_KEY.
provider "b2" {
}

variable "bucket_name" {
  description = "Globally unique backup bucket name. Null keeps offsite provisioning disabled."
  type        = string
  default     = null
  validation {
    condition     = var.bucket_name == null || can(regex("^[A-Za-z0-9-]{6,50}$", var.bucket_name))
    error_message = "Use a 6–50 character B2 bucket name containing letters, numbers, and hyphens."
  }
}

resource "b2_bucket" "offsite" {
  count       = var.bucket_name == null ? 0 : 1
  bucket_name = var.bucket_name
  bucket_type = "allPrivate"

  lifecycle {
    prevent_destroy = true
  }
}

resource "b2_application_key" "backup" {
  count        = var.bucket_name == null ? 0 : 1
  key_name     = "${var.bucket_name}-backup"
  bucket_ids   = [b2_bucket.offsite[0].bucket_id]
  capabilities = ["listBuckets", "listFiles", "readFiles", "writeFiles", "deleteFiles"]
}

output "bucket_id" {
  value = try(b2_bucket.offsite[0].bucket_id, null)
}

output "backup_key_id" {
  value = try(b2_application_key.backup[0].application_key_id, null)
}

output "backup_application_key" {
  value     = try(b2_application_key.backup[0].application_key, null)
  sensitive = true
}
