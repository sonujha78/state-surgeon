# Runbook 06: Provider and module upgrades without surprises

## Symptom
A provider version bump (or a loose constraint like `>= 5.0`) changes defaults, deprecates arguments, or shows a diff on every environment at once.

## Prevention
- Pin with `~>` and commit `.terraform.lock.hcl` for every environment (not for modules).
- Add hashes for all platforms the team uses: `terraform providers lock -platform=linux_amd64 -platform=darwin_arm64 -platform=windows_amd64`.
- Upgrade in a dedicated pull request, never mixed with feature changes.

## Safe rollout
1. Read the provider changelog and upgrade guide for breaking changes.
2. Dev first: `terraform init -upgrade`, `terraform validate` (look for deprecation warnings), `terraform plan` (expect no changes, or only understood ones).
3. Run module tests: `terraform test` in every module.
4. Repeat for staging, then prod, one environment per step, with a drift check after each.
5. Rollback: restore the previous constraint and lock file from Git, then `terraform init -upgrade=false`.

## If the plan shows unexpected diffs
Do not apply. Compare against the changelog, pin back to the last good version, and fix the code in a separate pull request.

## Guard rails
- Pinned constraints and committed lock files with multi-platform hashes.
- CI runs fmt, validate, module tests and plan on every pull request.
- One environment at a time, dev before prod.
