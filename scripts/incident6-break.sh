#!/usr/bin/env bash
# Incident 6: a provider major-version bump in dev (local working tree only).
set -uo pipefail
cd "$(dirname "$0")/.."
sed -i 's/version = "~> 5.70"/version = "~> 6.0"/' envs/dev/backend.tf modules/*/versions.tf
cd envs/dev
terraform init -upgrade -input=false 2>&1 | grep -E 'Installing|Installed|Error|error' || true
terraform plan -no-color -lock=false 2>&1 | grep -E 'Error|Warning|Plan:|No changes|will be|deprecated|~ ' | head -25
