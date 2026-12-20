#!/usr/bin/env bash
# Usage: scripts/drift-check.sh [env ...]   (default: dev staging prod)
# Exit codes: 0 = no drift, 1 = error, 2 = drift detected
set -uo pipefail

ENVS=${*:-dev staging prod}
rc=0

for e in $ENVS; do
  terraform -chdir="envs/$e" init -input=false >/dev/null 2>&1
  terraform -chdir="envs/$e" plan -detailed-exitcode -input=false -lock=false >"/tmp/drift-$e.log" 2>&1
  code=$?
  case $code in
    0) echo "[OK]    $e: no drift" ;;
    2)
      echo "[DRIFT] $e: infrastructure differs from code (see /tmp/drift-$e.log)"
      [ "$rc" -lt 2 ] && rc=2
      if [ -n "${ALERT_WEBHOOK:-}" ]; then
        curl -s -X POST -H 'Content-Type: application/json' \
          -d "{\"text\":\"Terraform drift detected in $e\"}" "$ALERT_WEBHOOK" >/dev/null
      fi
      ;;
    *)
      echo "[ERROR] $e: plan failed (exit $code)"
      tail -5 "/tmp/drift-$e.log"
      rc=1
      ;;
  esac
done

exit $rc
