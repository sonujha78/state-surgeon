#!/usr/bin/env bash
# Incident 4: a bad state write wipes staging's state (resources still exist in reality).
set -euo pipefail
export AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test AWS_DEFAULT_REGION=us-east-1
EP="--endpoint-url=http://localhost:4566"
KEY="s3://state-surgeon-tfstate/envs/staging/terraform.tfstate"

aws $EP s3 cp "$KEY" /tmp/staging-good.tfstate >/dev/null
python3 - <<'PY'
import json
s = json.load(open("/tmp/staging-good.tfstate"))
s["serial"] += 1
s["resources"] = []
s["outputs"] = {}
json.dump(s, open("/tmp/staging-bad.tfstate", "w"))
PY
aws $EP s3 cp /tmp/staging-bad.tfstate "$KEY" >/dev/null
echo "Staging state overwritten with an empty state."
