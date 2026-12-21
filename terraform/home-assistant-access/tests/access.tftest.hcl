mock_provider "cloudflare" {}

variables {
  account_id = "00000000000000000000000000000000"
  domain     = "example.org"
}

run "native_login_only_for_exact_home_assistant_hosts" {
  command = plan
  assert {
    condition     = length(cloudflare_zero_trust_access_application.home_assistant) == 2
    error_message = "Only the two Home Assistant aliases should be managed."
  }
  assert {
    condition = toset([
      for app in cloudflare_zero_trust_access_application.home_assistant : app.domain
    ]) == toset(["home-assistant.example.org", "homeassistant.example.org"])
    error_message = "The native app exception must not match other hosts or wildcards."
  }
  assert {
    condition = alltrue([
      for app in cloudflare_zero_trust_access_application.home_assistant : app.policies[0].decision == "bypass"
    ])
    error_message = "The phone app must reach Home Assistant's native authentication."
  }
}
