# Runbook 03: Refactoring Terraform code without destroying infrastructure

## Symptom
A rename or move (module renamed, resource moved into a module) makes `terraform plan` show destroy + create for resources that must survive (buckets, VPCs, databases).

## Why it happens
Terraform tracks resources by address (`module.storage.aws_s3_bucket.this`). A new address means a new resource, so the old one is planned for deletion.

## Diagnose
1. Read the plan: look for the same resource type appearing as both `will be destroyed` and `will be created`.
2. Run the OPA check on the plan JSON. Protected types (bucket, VPC, lock table) fail the policy:
   `terraform show -json tfplan > plan.json` then `conftest test --policy policies plan.json`

## Fix
Tell Terraform it is the same object with a `moved` block (commit it with the rename):
```hcl
moved {
  from = module.storage
  to   = module.data_store
}
```
Re-plan: it must say `has moved to` with `0 to destroy`. Apply to store the new address in state.

Alternatives: `terraform state mv` (imperative, not reviewable in a PR) and `removed { lifecycle { destroy = false } }` to stop managing something without deleting it. Prefer `moved`, because it is code-reviewed and works for every environment.

## Guard rails
- OPA policy denies any plan that deletes protected resource types.
- Review every plan for destroy lines before approval.
- Keep `moved` blocks in the codebase until all environments have applied them.
