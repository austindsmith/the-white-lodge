#!/usr/bin/env bash
set -euo pipefail
expected_context="${KUBE_CONTEXT:-the-white-lodge}"
test "$(kubectl config current-context)" = "$expected_context" || {
  echo "Select the expected context: $expected_context" >&2
  exit 1
}
age_key_file="${SOPS_AGE_KEY_FILE:-${HOME}/.config/sops/age/keys.txt}"
test -r "$age_key_file" || { echo "Set SOPS_AGE_KEY_FILE to your age key file" >&2; exit 1; }
kubectl create secret generic sops-age \
  --namespace=flux-system \
  --from-file="age.agekey=$age_key_file" \
  --dry-run=client -o yaml | kubectl apply -f -
