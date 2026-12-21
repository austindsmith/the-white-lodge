#!/usr/bin/env bash
set -euo pipefail
expected_context="${KUBE_CONTEXT:-the-white-lodge}"
test "$(kubectl config current-context)" = "$expected_context" || {
  echo "Select the expected context: $expected_context" >&2
  exit 1
}
kubectl create namespace flux-system --dry-run=client -o yaml | kubectl apply -f -
