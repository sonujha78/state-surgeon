# Runbook 04: State corruption and recovery

## Symptom
`terraform plan` wants to create resources that already exist (for example "13 to add" on a live environment), or state shows far fewer resources than reality.

## First rule
Do NOT run `terraform apply`. It would try to create duplicates or fail halfway and make things worse.

## Diagnose
1. List state versions (bucket versioning is on). Against LocalStack: `curl "http://localhost:4566/<bucket>?versions&prefix=envs/<env>/terraform.tfstate"`. On AWS: `aws s3api list-object-versions`.
2. The latest version is suspiciously small. Find the newest version with a normal size from before the incident.
3. Download that version and compare `lineage` (must match) and `serial` (must be lower than the bad one).

## Fix
1. Download the good version: `curl ".../terraform.tfstate?versionId=<ID>" -o good.tfstate`.
2. Bump its `serial` above the current one. Terraform refuses to push a lower serial.
3. `terraform state push good.tfstate`.
4. `terraform plan -detailed-exitcode` must return 0. If not, review the diff, then `terraform import` or `terraform state rm` for the leftovers.

## If no good version exists
Rebuild state with `import` blocks, one per resource, then plan until it is clean.

## Guard rails
- Versioned and encrypted state bucket (bootstrap).
- `scripts/state-backup.sh` keeps timestamped local copies of every environment's state.
- Restrict write access to the state bucket to the CI role only, and keep CI concurrency per environment.
- Never force-unlock without the diagnose steps in Runbook 01.
