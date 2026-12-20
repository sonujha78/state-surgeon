# Runbook 02: Console hotfix and configuration drift

## Symptom
`scripts/drift-check.sh` reports `[DRIFT]` for an environment, or `terraform plan` shows changes nobody committed.

## Diagnose
1. Reality vs state: `terraform plan -refresh-only` shows what changed outside Terraform.
2. State vs code: `terraform plan` shows what Terraform would do to bring reality back to code.
3. Ask who changed it (CloudTrail in real AWS) and why. A hotfix made during an outage may be the correct setting.
4. Watch for blind spots: if a manual change does NOT show up in the plan, Terraform is not authoritative over that object (see Lesson below).

## Decide
- Change was wrong or temporary: revert. `terraform apply` puts reality back to the code.
- Change was right (needed in production): reconcile into code first through a pull request, then apply. Never leave reality ahead of code.
- Never silence drift with `ignore_changes` unless the difference is a known false positive, with a comment explaining why.

## Lesson from this lab
Security group rules created as standalone `aws_vpc_security_group_*_rule` resources are invisible when someone adds an extra rule by hand. Inline `ingress`/`egress` blocks make the security group authoritative, so any extra rule becomes drift. The refactor used `removed` blocks with `destroy = false` so the old rule resources were forgotten in state without touching real rules.

## Guard rails
- Scheduled `scripts/drift-check.sh` per environment, exit code 2 raises an alert (set `ALERT_WEBHOOK`).
- Authoritative inline security group rules.
- OPA policy blocks 0.0.0.0/0 ingress on every plan.
