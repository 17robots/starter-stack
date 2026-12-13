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
| **7. Cloud Production** | + **AWS, Cloudflare & SSH** | Everything outside `desk` (VPC, RDS Postgres, S3, ECR, IAM, DNS, EC2 VMs, host sysctl) + SSH-installed `dial`/`desk`/`door` | [stages/07-cloud-production](stages/07-cloud-production/README.md) |

---

## 30-Second Quick Start

Requires [mise](https://mise.jdx.dev/) (Linux `x86_64`/`aarch64` or Apple Silicon macOS — prefer Homebrew or `curl`? See [`brew tap 17robots/tap`](https://github.com/17robots/homebrew-tap) or [`install.sh`](https://17robots.github.io/docs/install.html#one-shot-verified-installer-no-mise-or-brew-required)):

```bash
git clone https://github.com/17robots/starter-stack.git
cd starter-stack

# Install exact signed releases pinned in mise.toml + mise.lock
mise trust && mise install

# Boot all 4 populated web consoles (Dial, Door, Desk, Deck) in 10 seconds (Ctrl-C cleans up)
mise exec -- deck run demo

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
│   ├── 06-dam/                     #   + minimal standalone dam stack & full-stack guide
│   └── 07-cloud-production/        #   + AWS/Cloudflare/SSH infra outside desk -> dial/desk/door/app
├── images/app.image.dcf            # draw: full OCI container recipe with verify/healthcheck
├── secrets/app.secrets.example.dcf # dial/dcf: secret layout (plaintext ignored by git)
├── infra/
│   ├── stack.dcf                   # dam: wires draw -> dial -> desk + door -> workloads
│   ├── policy.dcf                  # dam: Policy-as-Code guardrails
│   └── stack.test.dcf              # dam test: offline mocked plan/apply tests
├── access/door.dcf                 # door: zero-trust roles & private targets
└── cluster/cluster.dcf             # desk: hardened workload manifest + admission policies
```

## How the Full Stack Connects (and Where `dam` Fits)

It helps to think of the suite in three layers:

1. **The specialists** — `draw` (builds images), `dial` (holds secrets & KMS), `desk` (runs containers), and `door` (zero-trust access). Each works completely standalone (Stages 2–5).
2. **`dam` — the infrastructure & wiring layer (`infra/stack.dcf`)** — instead of starting four servers in four terminals and copy-pasting tokens between them, `dam` provisions where they run (local processes, SSH systemd hosts, or cloud VMs/VPCs on AWS, GCP, or DigitalOcean) and wires them together in dependency order via `${ref.*}` references — with state tracking, drift detection, policy guardrails (`infra/policy.dcf`), and clean teardown.
3. **`deck` — the front door & change-control layer (`deck.dcf`)** — runs your everyday commands (`dev`, `validate`, `test`) and wraps `dam plan` → human approval → `dam apply` into a repeatable pipeline.

```mermaid
flowchart LR
  deck["deck (deck.dcf)<br/>validate · approve · deploy"] --> dam["dam (infra/stack.dcf)<br/>provisions & wires everything"]
  dam --> draw["draw.image<br/>images/app.image.dcf"]
  dam --> dial["dial.server<br/>KMS + signing_secret + token"]
  dial -- "ephemeral token + KMS" --> desk["desk.control_plane + agent<br/>cluster/cluster.dcf"]
  draw -- "image ref" --> desk
  dial --> door["door.server + target<br/>access/door.dcf"]
  door -. "audited /app/starter-app & tunnels" .-> desk
```

### What `dam` replaces vs. running Stages 2–5 by hand

| Without `dam` (Stages 2–5 manually) | With `dam` (`infra/stack.dcf`) |
| :--- | :--- |
| Run `draw build` manually before deploying | `app_image { kind = draw.image }` builds & feeds its image ref downstream |
| Start `dial`, create KMS key, generate secret, mint a scoped token, copy-paste it into `desk` | `dial`, `dial_kms`, `app_secret`, and `desk_dial_token` pass `${ref.*}` automatically (zero plaintext secrets in state) |
| Start `desk` control plane + agent, wait until ready, run `desk apply` | `desk_cp` → `desk_worker` → `workloads { kind = desk.apply }` run in exact DAG order |
| Start `door` and manually register targets | `door_gw` → `door_app_target` register and keep targets in sync |
| Re-do every step on each server or cloud VM | Add `host`/`user`/`key` (or `aws.*`/`do.*` resources) in `infra/stack.dcf` — `dam` installs and manages systemd services over SSH |

### Which file do I edit?

| When you want to change… | Edit this file | Owned by |
| :--- | :--- | :--- |
| Application code or tests | [`app/server.py`](app/server.py) | your app |
| How the container image is built | [`images/app.image.dcf`](images/app.image.dcf) | `draw` |
| Workloads, replicas, health checks, security policy | [`cluster/cluster.dcf`](cluster/cluster.dcf) | `desk` |
| Who can access which private targets | [`access/door.dcf`](access/door.dcf) | `door` |
| **Where** the platform runs & how tools wire together | [`infra/stack.dcf`](infra/stack.dcf) + [`infra/policy.dcf`](infra/policy.dcf) | **`dam`** |
| Everyday dev commands & gated deploy pipelines | [`deck.dcf`](deck.dcf) | `deck` |

## Built-In Web Consoles (`kit/ui`)

Every server tool (`desk`, `door`, `dial`, `deck`) ships an embedded web console at `/ui` with **Simple | Full** mode, **Dark / Light / Warm** themes, and a live **17robots suite** sidebar switcher:

| Desk (Workloads, SSE Logs & Rollouts) | Door (Targets, JIT Approvals & App Launcher) |
| :---: | :---: |
| ![Desk Web Console](docs/screenshots/desk.png) | ![Door Web Console](docs/screenshots/door.png) |

| Dial (App Secrets, KMS, PKI & 2FA Vault) | Deck (Zero-JS Stacks & Approval Gates) |
| :---: | :---: |
| ![Dial Web Console](docs/screenshots/dial.png) | ![Deck Web Console](docs/screenshots/deck.png) |

## Suite Links & Docs

- Hub: [17robots.github.io](https://17robots.github.io/)
- Docs: [dcf](https://17robots.github.io/dcf/) · [deck](https://17robots.github.io/deck/) · [draw](https://17robots.github.io/draw/) · [desk](https://17robots.github.io/desk/) · [dial](https://17robots.github.io/dial/) · [door](https://17robots.github.io/door/) · [dam](https://17robots.github.io/dam/)
