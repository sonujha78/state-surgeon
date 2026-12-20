# Runbook 05: Secrets leaked into Terraform state or Git

## Symptom
A password, token or key is hardcoded in `.tf`/`.tfvars`, committed to Git, or visible in `terraform state pull`.

## Facts to remember
- Terraform state stores resource attributes in plain text, even if variables are marked `sensitive`. `sensitive` only hides values in CLI output.
- Anything that reached Git history or a shared state file must be treated as compromised.

## Respond (in this order)
1. Rotate the credential immediately. Rotation matters more than cleanup.
2. Remove the secret from code. Terraform manages only the secret container; the value is set out of band (rotation job or `put-secret-value`), so it never enters code or state.
3. `terraform apply`, then verify: `terraform state pull | grep -c <old value>` must be 0.
4. If it was committed, purge history (`git filter-repo`), force-push, and tell everyone to re-clone. The old value stays burned either way.
5. Check state bucket access logs for who could have read the state.

## Guard rails
- `scripts/secret-scan.sh` runs as a pre-commit hook (`git config core.hooksPath .githooks`) and as a CI job.
- checkov runs in CI.
- State bucket: encrypted, versioned, public access blocked, write/read limited to the CI role.
- Secrets live in a secrets manager and are read by the application at runtime, not injected through Terraform.
