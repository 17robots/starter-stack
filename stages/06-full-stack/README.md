# Stage 6 — The Full Stack (`dam` + Gated `deck`)

**Tools used:** `dcf` + `deck` + `draw` + `dial` + `desk` + `door` + **`dam`** (all 7 tools, wired declaratively in the repository root)

In Stages 1–5 you started each tool by hand so you could see what each piece does on its own. The **repository root** puts the whole platform under declarative Infrastructure-as-Code with `dam` and an approval-gated `deck` pipeline:

| File | Role |
| :--- | :--- |
| [`infra/stack.dcf`](../../infra/stack.dcf) | Declares `draw.image` → `dial.server` + `dial.transit_key` + `dial.kv_secret` + `dial.token` → `desk.control_plane` + `desk.agent` + `door.server` + `door.target` → `desk.apply` in one dependency graph. |
| [`infra/policy.dcf`](../../infra/policy.dcf) | Policy-as-Code guardrails (forbids `dev = true` in `prod`, requires `record_session = true` on `door.target`, requires `desk.control_plane` to wire `dial_kms_key`). |
| [`infra/stack.test.dcf`](../../infra/stack.test.dcf) | Offline `dam test` suite with mocked providers verifying fresh plan, apply, and clean re-plan. |
| [`deck.dcf`](../../deck.dcf) | One CLI for everyday local recipes (`dev`, `validate`, `test`, `graph`) **and** the approval-gated `deploy` pipeline (`validate` → `dam plan` → human approval → `dam apply`). |
| [`mise.toml`](../../mise.toml) + [`mise.lock`](../../mise.lock) | Pins exact signed releases + checksums + GitHub attestations across Linux (`x86_64`, `aarch64`) and macOS (`aarch64`). |

## Try the full stack (offline, zero servers needed)

```bash
# Validate every file, schema, and policy (root + all 5 progression stages)
mise exec -- deck run validate

# Run app unit tests + offline mocked dam plan/apply tests
mise exec -- deck run test

# Inspect the full resource dependency graph
mise exec -- deck run graph
```

### Going from local to real servers
In [`infra/stack.dcf`](../../infra/stack.dcf), `dial.server`, `desk.control_plane`, `desk.agent`, and `door.server` omit `host` so they run locally. Add `host`, `user`, and `key` (or swap in `do.*` / `aws.*` resources) and `dam` installs and manages them over SSH as systemd services.

**Previous:** [← Stage 5 (`door`)](../05-door/README.md) · **Back to top:** [Repository README](../../README.md)
