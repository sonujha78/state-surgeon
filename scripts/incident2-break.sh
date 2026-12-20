#!/usr/bin/env bash
# Incident 2: simulate manual console hotfixes on prod (drift from code).
set -euo pipefail
export AWS_ACCESS_KEY_ID=test AWS_SECRET_ACCESS_KEY=test AWS_DEFAULT_REGION=us-east-1
EP="--endpoint-url=http://localhost:4566"

SG=$(aws $EP ec2 describe-security-groups \
  --filters Name=group-name,Values=state-surgeon-prod-app \
  --query 'SecurityGroups[0].GroupId' --output text)

# hotfix 1: someone opens port 9000 in the console
aws $EP ec2 authorize-security-group-ingress --group-id "$SG" \
  --protocol tcp --port 9000 --cidr 10.30.0.0/16 >/dev/null

# hotfix 2: someone suspends bucket versioning
aws $EP s3api put-bucket-versioning --bucket state-surgeon-prod-data \
  --versioning-configuration Status=Suspended

echo "Manual changes applied to prod (SG $SG)."
