# Stage 6 — Declarative Infrastructure with `dam` (and the Full Stack)

**Tools used:** `dcf` + `deck` + `draw` + `desk` + `dial` + `door` + **`dam`** (all 7 tools)

## Why `dam` exists in the project

In Stages 2–5 you ran `draw`, `desk`, `dial`, and `door` individually by hand — starting servers in separate terminals, creating secrets, minting tokens, and applying configs in the right order.

**`dam` doesn't replace those tools — it provisions and wires them together.** Think of `dam` as the glue & infrastructure engine underneath the whole repo:
- **Provisions the environment**: local processes on your laptop, systemd services over SSH on homelab machines, or VPCs/VMs/firewalls on AWS, GCP, and DigitalOcean.
- **Connects the other tools automatically**: `${ref.dial.addr}`, `${ref.desk_dial_token.token}`, and `${ref.app_image.image}` build an explicit dependency graph so `dam` creates resources in the right order without copy-pasting secrets or URLs.
- **Keeps everything safe and repeatable**: tracks state, detects drift (`dam drift`), enforces guardrails (`infra/policy.dcf`), supports offline mocked tests (`infra/stack.test.dcf`), and tears down cleanly (`dam plan --destroy --out`).
- **Still hands off day-to-day config to the specialists**: `dam` points at [`images/app.image.dcf`](../../images/app.image.dcf), [`cluster/cluster.dcf`](../../cluster/cluster.dcf), and [`access/door.dcf`](../../access/door.dcf) rather than duplicating their contents — and [`deck.dcf`](../../deck.dcf) wraps `dam plan` → human approval → `dam apply` as the deploy pipeline.

Start with Part A below to see `dam`'s plan/apply/destroy loop in 15 lines, then explore Part B in the repository root.

## Part A — Try `dam` standalone (zero servers or cloud needed)

[stack.dcf](stack.dcf) manages a single `local.file` with an input and an output so you can see `dam`'s plan → apply → drift/re-plan → destroy loop immediately:

```bash
cd stages/06-dam

# Validate, plan, apply, and inspect outputs
mise exec -- dam validate stack.dcf
mise exec -- dam plan stack.dcf
mise exec -- dam apply stack.dcf
mise exec -- dam output --state .dam/state.db

# Clean up when done (exact-plan destroy)
mise exec -- dam plan --destroy stack.dcf --out .dam/destroy.plan
mise exec -- dam apply .dam/destroy.plan
```

## Part B — The Complete Wired Stack (Repository Root)

The repository root scales the exact same `.dcf` pattern up to manage the entire platform declaratively:

| File | Role |
| :--- | :--- |
| [`infra/stack.dcf`](../../infra/stack.dcf) | Declares `draw.image` → `dial.server` + `dial.transit_key` + `dial.kv_secret` + `dial.token` → `desk.control_plane` + `desk.agent` + `door.server` + `door.target` → `desk.apply` in one dependency graph. |
| [`infra/policy.dcf`](../../infra/policy.dcf) | Policy-as-Code guardrails (forbids `dev = true` in `prod`, requires `record_session = true` on `door.target`, requires `desk.control_plane` to wire `dial_kms_key`). |
| [`infra/stack.test.dcf`](../../infra/stack.test.dcf) | Offline `dam test` suite with mocked providers verifying fresh plan, apply, and clean re-plan. |
| [`deck.dcf`](../../deck.dcf) | One CLI for everyday local recipes (`dev`, `validate`, `test`, `graph`) **and** the approval-gated `deploy` pipeline (`validate` → `dam plan` → human approval → `dam apply`). |
| [`mise.toml`](../../mise.toml) + [`mise.lock`](../../mise.lock) | Pins exact signed releases + checksums + GitHub attestations across Linux (`x86_64`, `aarch64`) and macOS (`aarch64`). |

```bash
# Validate every file, schema, and policy (root + all 6 progression stages)
mise exec -- deck run validate

# Run app unit tests + offline mocked dam plan/apply tests
mise exec -- deck run test

# Inspect the full 10-resource dependency DAG
mise exec -- deck run graph
```

### Going from local to real servers
In [`infra/stack.dcf`](../../infra/stack.dcf), `dial.server`, `desk.control_plane`, `desk.agent`, and `door.server` omit `host` so they run locally. Add `host`, `user`, and `key` (or swap in `do.*` / `aws.*` resources) and `dam` installs and manages them over SSH as systemd services.

**Previous:** [← Stage 5 (`door`)](../05-door/README.md) · **Next:** [Stage 7 — Cloud Production (VPC, RDS, S3, DNS, VMs, SSH → `desk`) →](../07-cloud-production/README.md)
