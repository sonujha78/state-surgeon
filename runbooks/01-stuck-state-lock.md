# Runbook 01: Stuck Terraform state lock

## Symptom
`terraform plan/apply` fails with `Error acquiring the state lock` and shows Lock Info (ID, Who, Created).

## Diagnose first (never force-unlock blindly)
1. Is anything still running? Check the CI run for that environment and `pgrep -af "terraform apply"` on the owner's machine.
2. Read the lock: `aws s3 cp s3://<bucket>/envs/<env>/terraform.tfstate.tflock -` (owner, operation, created time).
3. Compare lock time with the state file's last-modified time. State older than the lock means the apply died before writing anything, so there is no half-applied state.
4. Contact the lock owner. If unreachable and the process is confirmed dead, continue.

## Fix
```bash
cd envs/<env>
terraform force-unlock -force <LOCK_ID>
terraform plan -detailed-exitcode   # exit 0 = clean, 2 = review the diff
```

If the apply died mid-way (state newer than lock, or resources partly created), do not just unlock: run a plan, review it, and follow Runbook 04 (state recovery) if the plan looks wrong.

## Guard rails
- CI uses one concurrency group per environment, so applies never overlap.
- CI plans use `-lock-timeout=5m`, so a short-lived lock makes the job wait instead of failing.
- Force-unlock is only allowed after the diagnose steps above.
