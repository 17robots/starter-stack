# 17robots starter-stack

[![ci](https://github.com/17robots/starter-stack/actions/workflows/ci.yml/badge.svg)](https://github.com/17robots/starter-stack/actions/workflows/ci.yml)

A runnable, progressive reference repository for the **[17robots](https://17robots.github.io/)** infrastructure suite (`dcf`, `deck`, `draw`, `desk`, `dial`, `door`, `dam`).

Start with **one 15-line file** to run and test a tiny HTTP service, then layer in one tool at a time until you reach the full declarative, policy-checked, zero-trust stack in the repository root.

---

## Start Simple → Build Up (`stages/`)

Every stage uses the exact same zero-dependency Python service ([`app/server.py`](app/server.py)). Stop at whichever stage matches what you need:

| Stage | Tools Added | What It Solves | Guide |
| :--- | :--- | :--- | :--- |
| **1. Tasks** | [`deck`](https://17robots.github.io/deck/) | Replace `Makefile` / `justfile` with schema-checked recipes (`dev`, `test`) | [stages/01-deck](stages/01-deck/README.md) |
| **2. Image** | + [`draw`](https://17robots.github.io/draw/) | Package the app into a reproducible, non-root OCI image (no Dockerfile) | [stages/02-draw](stages/02-draw/README.md) |
| **3. Runtime** | + [`desk`](https://17robots.github.io/desk/) | Run replicas with `/healthz` checks, live logs, and a built-in web console | [stages/03-desk](stages/03-desk/README.md) |
| **4. Secrets** | + [`dial`](https://17robots.github.io/dial/) | Inject `dial://app/signing_secret` at runtime + enforce non-root admission policies | [stages/04-dial](stages/04-dial/README.md) |
| **5. Access** | + [`door`](https://17robots.github.io/door/) | Audited browser (`/app/starter-app`) & tunnel access + break-glass admin approval | [stages/05-door](stages/05-door/README.md) |
| **6. IaC & Full Stack** | + [`dam`](https://17robots.github.io/dam/) | Minimal standalone `dam` stack + full declarative IaC wiring every tool, policy guardrails & gated `deploy` | [stages/06-dam](stages/06-dam/README.md) |

---

## 30-Second Quick Start

Requires [mise](https://mise.jdx.dev/) (Linux `x86_64`/`aarch64` or Apple Silicon macOS):

```bash
git clone https://github.com/17robots/starter-stack.git
cd starter-stack

# Install exact signed releases pinned in mise.toml + mise.lock
mise trust && mise install

# See every local & pipeline recipe
mise exec -- deck list

# Validate every .dcf file, schema, and policy (root + all 5 progression stages)
mise exec -- deck run validate

# Run app unit tests + offline mocked dam plan/apply tests (zero servers or cloud needed)
mise exec -- deck run test

# Print the full resource dependency DAG
mise exec -- deck run graph

# Run starter-app locally on http://127.0.0.1:8080
mise exec -- deck run dev
```

---

## Full Repository Layout (Stage 6)

```text
starter-stack/
├── mise.toml + mise.lock           # exact signed releases + sha256 + GitHub attestations
├── deck.dcf                        # local tasks + approval-gated `deploy` pipeline
├── app/                            # tiny zero-dep Python HTTP service + unit tests
├── stages/                         # step-by-step progression (Stage 1 -> Stage 6)
│   ├── 01-deck/                    #   1 tool: deck.dcf only
│   ├── 02-draw/                    #   + OCI image recipe
│   ├── 03-desk/                    #   + Desk workload manifest
│   ├── 04-dial/                    #   + Dial runtime secrets + admission policy
│   ├── 05-door/                    #   + Door zero-trust gateway & browser launcher
│   └── 06-dam/                     #   + minimal standalone dam stack & full-stack guide
├── images/app.image.dcf            # draw: full OCI container recipe with verify/healthcheck
├── secrets/app.secrets.example.dcf # dial/dcf: secret layout (plaintext ignored by git)
├── infra/
│   ├── stack.dcf                   # dam: wires draw -> dial -> desk + door -> workloads
│   ├── policy.dcf                  # dam: Policy-as-Code guardrails
│   └── stack.test.dcf              # dam test: offline mocked plan/apply tests
├── access/door.dcf                 # door: zero-trust roles & private targets
└── cluster/cluster.dcf             # desk: hardened workload manifest + admission policies
```

## How the Full Stack Connects

```mermaid
flowchart LR
  deck["deck<br/>validate · approve · deploy"] --> dam["dam<br/>infra/stack.dcf"]
  dam --> draw["draw.image<br/>starter-app OCI"]
  dam --> dial["dial.server<br/>KMS + signing_secret + token"]
  dial --> desk["desk.control_plane + agent<br/>cluster/cluster.dcf"]
  draw --> desk
  dial --> door["door.server + target<br/>access/door.dcf"]
  door -. "audited /app/starter-app & tunnels" .-> desk
```

- **Local vs remote servers**: [`infra/stack.dcf`](infra/stack.dcf) omits `host` on `dial.server`, `desk.control_plane`, `desk.agent`, and `door.server` so it runs locally. Add `host`, `user`, and `key` (or cloud resources like `do.*` / `aws.*`) to install and manage them over SSH as systemd services.
- **Zero plaintext secrets in state**: `dial.kv_secret` generates `app/signing_secret` inside `dial`, `dial.token` mints a least-privilege ephemeral token for `desk`, and `cluster/cluster.dcf` resolves `APP_SECRET = "dial://app/signing_secret"` at runtime.

## Suite Links & Docs

- Hub: [17robots.github.io](https://17robots.github.io/)
- Docs: [dcf](https://17robots.github.io/dcf/) · [deck](https://17robots.github.io/deck/) · [draw](https://17robots.github.io/draw/) · [desk](https://17robots.github.io/desk/) · [dial](https://17robots.github.io/dial/) · [door](https://17robots.github.io/door/) · [dam](https://17robots.github.io/dam/)
