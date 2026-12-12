# starter-stack

A minimal, readable reference repository showing the standard project layout for all seven **17robots** tools working together:

```text
starter-stack/
├── mise.toml + mise.lock          # pins exact signed releases of all 7 tools
├── deck.dcf                       # single entry point: local commands + gated deploy pipeline
├── app/                           # tiny zero-dep Python HTTP service + unit tests
├── images/app.image.dcf           # draw: OCI container recipe
├── secrets/app.secrets.example.dcf# dial/dcf: secret layout (plaintext ignored by git)
├── infra/
│   ├── stack.dcf                  # dam: wires draw -> dial -> desk + door -> workloads
│   ├── policy.dcf                 # dam: Policy-as-Code guardrails
│   └── stack.test.dcf             # dam test: offline plan/apply tests with mocked providers
├── access/door.dcf                # door: zero-trust roles & private targets
└── cluster/cluster.dcf            # desk: admission policies + workload manifest
```

## Quick start

```bash
# Trust and install the pinned 17robots tools
mise trust && mise install

# List every local and pipeline recipe
mise exec -- deck list

# Validate every .dcf file, schema, and policy across all 7 tools
mise exec -- deck run validate

# Run app unit tests + offline dam plan/apply tests (no servers or cloud accounts needed)
mise exec -- deck run test

# Inspect the resource dependency graph (draw -> dial -> desk + door -> workloads)
mise exec -- deck run graph

# Run the HTTP app locally on http://127.0.0.1:8080
mise exec -- deck run dev
```

## How the pieces connect

1. **`images/app.image.dcf` (`draw`)** packages `app/server.py` into a non-root OCI image.
2. **`infra/stack.dcf` (`dam`)** declares the whole platform using first-class provider kinds (`draw.image`, `dial.server`, `dial.transit_key`, `dial.kv_secret`, `dial.token`, `desk.control_plane`, `desk.agent`, `door.server`, `door.target`, `desk.apply`).
   - Omit `host` to run locally; add `host`/`user`/`key` to run over SSH as systemd services.
   - `dial.kv_secret` generates `app/signing_secret` inside `dial` and `dial.token` mints a least-privilege ephemeral token for `desk` — zero plaintext secrets in `dam` state.
3. **`access/door.dcf` (`door`)** puts `starter-app` and `desk-api` behind audited zero-trust tunnels (`desk-api` requires break-glass approval).
4. **`cluster/cluster.dcf` (`desk`)** runs the container with non-root/read-only-rootfs admission policies and resolves `APP_SECRET = "dial://app/signing_secret"` from `dial` at runtime.
5. **`deck.dcf` (`deck`)** gives you one CLI for local tasks (`validate`, `test`, `dev`, `graph`) and gated deployments (`deploy` runs `validate` → `dam plan` → approval gate → `dam apply`).
