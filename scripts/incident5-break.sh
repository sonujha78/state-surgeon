#!/usr/bin/env bash
# Incident 5: a hardcoded DB password in prod code (random fake value, generated at run time).
set -euo pipefail
FAKE="Pr0d-$(openssl rand -hex 6)"
cd "$(dirname "$0")/../envs/prod"
cat > secrets.tf <<TF
resource "aws_secretsmanager_secret" "db" {
  name                    = "state-surgeon-prod-db"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id = aws_secretsmanager_secret.db.id
  secret_string = jsonencode({
    username = "app"
    password = "$FAKE"
  })
}
TF
terraform apply -auto-approve 2>&1 | grep -E 'Apply complete|Error'
echo "Leaked fake password now in code and state: $FAKE"
