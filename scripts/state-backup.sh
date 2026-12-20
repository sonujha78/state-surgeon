#!/usr/bin/env bash
# Pull a timestamped copy of every environment's state into backups/ (gitignored).
set -euo pipefail
cd "$(dirname "$0")/.."
ts=$(date -u +%Y%m%dT%H%M%SZ)
mkdir -p backups
for e in dev staging prod; do
  terraform -chdir="envs/$e" init -input=false >/dev/null
  terraform -chdir="envs/$e" state pull > "backups/$e-$ts.tfstate"
  echo "backed up $e -> backups/$e-$ts.tfstate"
done
