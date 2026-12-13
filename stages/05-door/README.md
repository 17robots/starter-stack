# Stage 5 — Add Zero-Trust Access with `door`

**Tools used:** `deck` + `draw` + `desk` + `dial` + **`door`**

Instead of exposing ports directly or handing out VPN keys to an entire subnet, place `starter-app` and `desk` behind `door` using [door.dcf](door.dcf). Developers get audited access to `starter-app` (either via `door connect starter-app` or directly in the browser at `/app/starter-app`), while `desk-api` requires break-glass approval.

## What was added
- [door.dcf](door.dcf): defines `admin`/`dev` roles and two private HTTP targets with session recording and JIT approval.

## Try it

```bash
# Validate the gateway config
mise exec -- door validate stages/05-door/door.dcf

# Start a local dev gateway + web portal (http://127.0.0.1:9200/ui)
mise exec -- door server --dev --config stages/05-door/door.dcf
```

Sign in to `http://127.0.0.1:9200/ui` and click **Open in Browser** on `starter-app` (or run `door connect starter-app`).

**Previous:** [← Stage 4 (`dial`)](../04-dial/README.md) · **Next:** [Stage 6 — Wire everything declaratively with `dam` + gated `deck` →](../06-full-stack/README.md)
