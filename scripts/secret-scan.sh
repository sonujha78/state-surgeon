#!/usr/bin/env bash
# Fail if Terraform files contain hardcoded secrets. Prints file:line only, never the value.
set -uo pipefail
cd "$(dirname "$0")/.."

pattern='^[[:space:]]*(password|passwd|secret|token|api_key|access_key|secret_key|private_key)[[:space:]]*=[[:space:]]*"[^"$][^"]{5,}"'
hits=$(grep -rEniI --include='*.tf' --include='*.tfvars' -e "$pattern" envs modules bootstrap 2>/dev/null | cut -d: -f1,2 || true)
keys=$(grep -rlI --include='*.tf' --include='*.tfvars' --include='*.sh' -e 'BEGIN [A-Z ]*PRIVATE KEY' -e 'AKIA[0-9A-Z]{16}' envs modules bootstrap 2>/dev/null || true)

if [ -n "$hits$keys" ]; then
  echo "SECRET SCAN FAILED: possible hardcoded secrets:"
  echo "$hits"
  echo "$keys"
  exit 1
fi
echo "secret scan: clean"
