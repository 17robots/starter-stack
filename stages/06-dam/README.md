# Stage 6 — Declarative Infrastructure with `dam` (and the Full Stack)

**Tools used:** `dcf` + `deck` + `draw` + `desk` + `dial` + `door` + **`dam`** (all 7 tools)

In Stages 1–5 you ran each tool by hand so you could see what each piece does on its own. Stage 6 introduces **`dam`** — first with a 15-line standalone stack you can `plan` and `apply` locally in two seconds, and then with the **complete 10-resource stack at the repository root** that wires all 6 tools together.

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

**Previous:** [← Stage 5 (`door`)](../05-door/README.md) · **Back to top:** [Repository README](../../README.md)
