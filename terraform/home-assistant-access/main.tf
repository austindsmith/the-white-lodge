terraform {
  required_version = ">= 1.7"
  backend "local" {
    path = "../../.tfstate/home-assistant-access/terraform.tfstate"
  }
  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "5.21.1"
    }
  }
}

# Authentication comes from CLOUDFLARE_API_TOKEN.
provider "cloudflare" {}

variable "account_id" {
  description = "Cloudflare account that owns the existing application tunnel."
  type        = string
  sensitive   = true
}

variable "domain" {
  description = "Public domain used by the Home Assistant ingress."
  type        = string
  default     = "thewhitelodge.org"
}

resource "cloudflare_zero_trust_access_application" "home_assistant" {
  for_each = toset(["home-assistant", "homeassistant"])

  account_id           = var.account_id
  name                 = "${each.key} native login"
  domain               = "${each.key}.${var.domain}"
  type                 = "self_hosted"
  session_duration     = "24h"
  app_launcher_visible = false

  destinations = [{
    type = "public"
    uri  = "${each.key}.${var.domain}"
  }]

  policies = [{
    name       = "Home Assistant native authentication"
    decision   = "bypass"
    precedence = 1
    include    = [{ everyone = {} }]
    require    = []
    reusable   = true
  }]
}
