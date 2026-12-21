#!/usr/bin/env bash
set -euo pipefail
expected_context="${KUBE_CONTEXT:-the-white-lodge}"
test "$(kubectl config current-context)" = "$expected_context" || {
  echo "Select the expected context: $expected_context" >&2
  exit 1
}
ssh_key_file="${FLUX_SSH_KEY_FILE:-${HOME}/.ssh/keys/austin@theblacklodge.org}"
test -r "$ssh_key_file" || { echo "Set FLUX_SSH_KEY_FILE to the Git deploy key" >&2; exit 1; }
flux bootstrap git \
  --silent \
  --context="$expected_context" \
  --url="${FLUX_GIT_URL:-ssh://git@github.com/austindsmith/the-white-lodge}" \
  --branch=main \
  --path=kubernetes/clusters/production \
  --private-key-file="$ssh_key_file"
