# State Surgeon

**A Terraform state and Infrastructure-as-Code incident lab.** Three environments, a production-style delivery pipeline, and six real-world incidents (stuck locks, drift, refactors that would destroy production, state corruption, leaked secrets, provider upgrades), each with a break script, a fix, a runbook and a guard rail.

Everything runs on one laptop using [LocalStack](https://www.localstack.cloud/), so it costs nothing.

![Terraform](https://img.shields.io/badge/Terraform-1.9%2B-7B42BC)
![License](https://img.shields.io/badge/license-MIT-green)

---

## 1. Why this project exists

Most Terraform tutorials stop at `init, plan, apply`. Real production work looks different. The days that hurt are the ones like these:

- An apply crashed halfway and the **state lock is stuck**, blocking the whole team.
- Someone fixed an outage from the console, and now `plan` wants to **revert the hotfix**.
- A module rename makes `plan` show **destroy + create for a production bucket**.
- Two applies overlapped and the **state file no longer matches reality**.
- A password ended up in **code, Git and the state file**.
- A **provider upgrade** changes defaults across every environment at once.

State Surgeon reproduces each of these on purpose, fixes them the way a senior engineer would, and leaves behind a guard rail so it cannot happen the same way twice.

## 2. Architecture

### 2.1 Environments and state

Three environments are built from the same modules. Each has its own state file in one shared, versioned and encrypted remote backend.

```mermaid
flowchart LR
  subgraph Modules
    N[network]
    S[storage]
    M[messaging]
    C[compute]
  end

  subgraph Environments
    D[envs/dev]
    ST[envs/staging]
    P[envs/prod]
  end

  N --> D
  S --> D
  M --> D
  C --> D
  N --> ST
  S --> ST
  M --> ST
  C --> ST
  N --> P
  S --> P
  M --> P
  C --> P

  D -->|state key envs/dev| B[(S3 state bucket<br/>versioned + encrypted<br/>native lockfile)]
  ST -->|state key envs/staging| B
  P -->|state key envs/prod| B

  D --> LS[LocalStack AWS]
  ST --> LS
  P --> LS
```

### 2.2 Delivery pipeline

```mermaid
flowchart LR
  Dev[Engineer] -->|pull request| PR[Pull Request]
  PR --> CI[ci workflow]
  PR --> PL[plan workflow]

  CI --> L1[fmt + validate + tflint]
  CI --> L2[terraform test per module]
  CI --> L3[OPA policy unit tests]
  CI --> L4[secret scan + checkov]

  PL --> P1[plan dev / staging / prod]
  P1 --> P2[OPA policy check on plan JSON]

  P2 --> R{Review + merge}
  R -->|main| A[apply workflow]

  A --> AD[dev apply: automatic]
  AD --> AS[staging apply: needs approval]
  AS --> AP[prod apply: needs approval]

  AP --> DR[post-apply drift check]
```

### 2.3 Incident lifecycle

```mermaid
flowchart LR
  B[Break script] --> S[Symptom]
  S --> DG[Diagnose]
  DG --> F[Fix]
  F --> V[Verify: plan clean, drift OK]
  V --> G[Guard rail]
  G --> RB[Runbook]
```

## 3. Stack

| Layer | Tool | Role in this project |
|---|---|---|
| IaC | Terraform 1.9+ (AWS provider `~> 6.0`) | Modules, three environments |
| State backend | S3 backend with native lockfile (`use_lockfile`) | Shared state, locking, versioning |
| Cloud emulator | LocalStack 3.8.1 (Docker Compose) | S3, SQS, SNS, EC2, IAM, Secrets Manager, STS |
| Module tests | `terraform test` with mock providers | Fast tests, no cloud needed |
| Static analysis | tflint, checkov, `terraform fmt/validate` | Catch problems before apply |
| Policy as code | Open Policy Agent via conftest | Block dangerous plans |
| Secret guard | `scripts/secret-scan.sh`, Git pre-commit hook | Stop hardcoded secrets |
| CI/CD | GitHub Actions | Lint, test, plan on PR, gated apply |
| Automation | Makefile, Bash | One-command lab control |

## 4. Repository layout

```text
state-surgeon/
  bootstrap/            # creates the state bucket (versioned, encrypted) and a lock table
  modules/
    network/            # VPC, 2 private subnets, security group with inline rules
    storage/            # S3 bucket: versioning, encryption, public access block
    messaging/          # SQS queue + dead-letter queue + SNS topic
    compute/            # launch template: IMDSv2 required, encrypted volume
  envs/
    dev/ staging/ prod/ # one folder per environment, own state key and CIDR
  policies/             # OPA rules and their unit tests
  runbooks/             # one runbook per incident
  scripts/              # break scripts, drift check, backup, secret scan
  .github/workflows/    # ci, plan, apply (+ reusable _apply-env)
  .githooks/            # pre-commit secret scan
  docker-compose.yml    # LocalStack
  Makefile
```

| Environment | VPC CIDR | Instance type | State key |
|---|---|---|---|
| dev | 10.10.0.0/16 | t3.micro | `envs/dev/terraform.tfstate` |
| staging | 10.20.0.0/16 | t3.micro | `envs/staging/terraform.tfstate` |
| prod | 10.30.0.0/16 | t3.large | `envs/prod/terraform.tfstate` |

## 5. Quick start

Requirements: Docker with Compose, Terraform 1.9+, Git. (The AWS CLI is optional.)

```bash
git clone https://github.com/sonujha78/state-surgeon.git
cd state-surgeon

make up                                   # start LocalStack

# 1. create the remote state backend
cd bootstrap && terraform init && terraform apply -auto-approve && cd ..

# 2. build an environment
cd envs/dev && terraform init && terraform apply -auto-approve && cd ../..

# 3. check for drift and run the policy tests
make drift
make policy-test
```

Useful targets:

| Command | What it does |
|---|---|
| `make up` / `make down` | Start or stop LocalStack |
| `make drift` | `terraform plan -detailed-exitcode` on every environment (exit 2 = drift) |
| `make policy-test` | Run the OPA policy unit tests (via Docker) |
| `make state-backup` | Save timestamped copies of every environment's state |
| `make secret-scan` | Scan Terraform files for hardcoded secrets |

To enable the pre-commit secret scan: `git config core.hooksPath .githooks`.

## 6. The six incidents

Each incident has a break script in `scripts/` and a runbook in `runbooks/`.

### Incident 1: The stuck state lock
**Story:** An apply dies while holding the lock (laptop sleep, CI runner killed). Everyone now gets `Error acquiring the state lock`.

**Diagnose first, never force-unlock blindly:**
1. Is any `terraform apply` still running?
2. Read the lock object (`terraform.tfstate.tflock`) for owner, operation and time.
3. Compare the lock time with the state file's last-modified time. State older than the lock means the apply died before writing, so nothing is half-applied.

**Fix:** `terraform force-unlock <LOCK_ID>`, then `terraform plan` must be clean.
**Guard rails:** one CI concurrency group per environment, `-lock-timeout=5m` on CI plans, and a runbook saying when force-unlock is and is not safe. See `runbooks/01-stuck-state-lock.md`.

### Incident 2: Console hotfix and drift
**Story:** During an outage someone opens a security group port and suspends bucket versioning by hand. Nothing changes in code.

**The twist:** `make drift` caught the versioning change but **missed the extra security group rule**. Security group rules built as standalone `aws_vpc_security_group_*_rule` resources are invisible when someone adds another rule by hand.

**Fix:** make the security group authoritative with inline `ingress`/`egress` blocks, so any extra rule becomes drift. The old standalone rule resources were dropped from state safely with `removed { lifecycle { destroy = false } }`, so the real rules were never touched. After that, re-running the break script is detected and `terraform apply` reverts it.
**Guard rails:** `scripts/drift-check.sh` (exit code 2 on drift, optional `ALERT_WEBHOOK`), authoritative security groups, OPA rule against `0.0.0.0/0` ingress. See `runbooks/02-console-hotfix-drift.md`.

### Incident 3: The refactor that would destroy production
**Story:** Renaming `module "storage"` to `module "data_store"` in prod looks harmless. Terraform sees new addresses and plans **4 destroys and 4 creates**, including the production bucket.

**Detect:** the OPA policy failed the plan: *deleting protected resource type aws_s3_bucket is not allowed*.
**Fix:** a `moved` block (`module.storage` to `module.data_store`). The plan becomes `0 to add, 0 to change, 0 to destroy`.
**Guard rails:** OPA denies deletes of buckets, VPCs and lock tables; plans are reviewed for destroy lines. See `runbooks/03-safe-module-refactor.md`.

### Incident 4: State corruption and recovery
**Story:** A bad state write wipes staging's state. The infrastructure is alive, but Terraform thinks nothing exists and plans to create 13 resources.

**Do not apply.** Instead:
1. List the versions of the state object (the bucket is versioned) and find the newest healthy one by size.
2. Verify the `lineage` matches and the `serial` is lower than the bad one.
3. Bump the serial above the current one (Terraform refuses to push a lower serial) and `terraform state push`.
4. `terraform plan` returns `No changes`.

**Guard rails:** versioned and encrypted state bucket, `scripts/state-backup.sh`, CI-only write access to state in real setups. See `runbooks/04-state-corruption-recovery.md`.

### Incident 5: Secrets in code, Git and state
**Story:** A database password is hardcoded in Terraform. It is now in the code, in Git history, and in plain text inside the state file (`sensitive` only hides it in CLI output).

**Detect:** `scripts/secret-scan.sh` flags the file and line (never printing the value). The first version had false positives (endpoint URLs, `http_tokens`), so the pattern was tightened to exact key names.
**Fix:** Terraform manages only the secret **container**; the value is set out of band and **rotated**. Afterwards `terraform state pull` contains neither the old nor the new password.
**Guard rails:** pre-commit hook, CI secret-scan job, checkov. See `runbooks/05-secrets-in-state-and-git.md`.

### Incident 6: Provider upgrade
**Story:** The AWS provider moves from `~> 5.70` to `~> 6.0`.

**Process over luck:** dev first (`init -upgrade`, `validate`, `plan`), then module tests, then staging, then prod, with a drift check after each. This time the plan was clean everywhere. The value is the repeatable process.
**Guard rails:** `~>` pinning, committed lock files with hashes for Linux, macOS and Windows, upgrades in their own pull request. See `runbooks/06-provider-upgrade.md`.

## 7. Guard rails at a glance

| Risk | Guard rail |
|---|---|
| Overlapping applies | CI concurrency group per environment |
| Waiting on a short lock | `-lock-timeout=5m` in CI |
| Destroying critical resources | OPA denies deletes of bucket, VPC and lock table |
| Open network access | OPA denies `0.0.0.0/0` ingress; authoritative security group rules |
| Silent drift | `scripts/drift-check.sh`, post-apply drift check |
| Lost or corrupted state | Versioned bucket, `make state-backup`, runbook 04 |
| Leaked secrets | Pre-commit hook, CI secret scan, checkov, secrets set out of band |
| Surprise upgrades | Pinned providers, lock files, staged rollout |
| Unreviewed production changes | Approval gates on staging and prod |

## 8. CI/CD workflows

| Workflow | Trigger | What it does |
|---|---|---|
| `ci` | Pull request, push to main | `fmt`, `validate`, tflint, `terraform test` for each module, OPA unit tests, secret scan, checkov |
| `plan` | Pull request touching modules, envs or policies | Starts LocalStack, plans dev, staging and prod in parallel, runs OPA on each plan JSON |
| `apply` | Push to main (modules or envs), or manual | Applies dev automatically, then staging and prod behind GitHub environment approvals, then runs a drift check |

## 9. Lessons learned (including the messy parts)

- **LocalStack is not AWS.** EC2 instances could not be read back after creation, so the compute module uses a **launch template** (which is also how an auto scaling group consumes instances in production). LocalStack also echoes tags back as a `tag_specifications` block, which showed up as permanent false drift. It is ignored with `ignore_changes` and a comment explaining why.
- **Detection has blind spots.** A drift check is only as good as Terraform's ownership of the object. Make things authoritative where it matters.
- **Dangerous plans need a machine check**, not only a human reviewer.
- **Scanners need tuning**, or teams learn to ignore them.
- **Rotate first, clean up second** when a secret leaks.

## 10. Limitations and future work

- The apply workflow runs against an ephemeral LocalStack in CI, so it demonstrates the gated pipeline, not a long-lived environment. Drift detection (`make drift`) is run locally.
- checkov runs in report mode (soft-fail) and does not block merges yet.
- Not included: cost estimation (Infracost), encrypted secrets in Git (SOPS), Terratest-style integration tests, scheduled nightly drift workflow against a real backend.
- The bootstrap also creates a DynamoDB lock table; the environments use the native S3 lockfile, so that table is kept only as the classic alternative.

## 11. What this project demonstrates

- How to handle a stuck state lock safely.
- How to detect drift and decide between reverting and reconciling.
- How to refactor Terraform code without destroying infrastructure.
- How to recover from corrupted or lost state.
- How to keep secrets out of code, Git and state, and what to do after a leak.
- How to roll out provider upgrades one environment at a time.
- How to enforce guard rails with policy as code and a gated pipeline.

## License

MIT, see [LICENSE](LICENSE).
