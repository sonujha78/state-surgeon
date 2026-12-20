# Terraform manages only the secret container. The value is set out of band
# (rotation job or put-secret-value), so it never lands in code or state.
resource "aws_secretsmanager_secret" "db" {
  name                    = "state-surgeon-prod-db"
  recovery_window_in_days = 0
}
