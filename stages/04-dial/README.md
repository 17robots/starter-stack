# Stage 4 — Move Secrets into `dial`

**Tools used:** `deck` + `draw` + `desk` + **`dial`**

Notice `app/server.py` checks `APP_SECRET` (`secret_configured: true`). Instead of putting secrets in `.env` files or manifests, store them in `dial` and reference `dial://app/signing_secret` in [cluster.dcf](cluster.dcf). This stage also turns on `desk` admission policies (non-root, read-only rootfs, drop all capabilities).

## What changed from Stage 3
- Added `secrets { APP_SECRET = "dial://app/signing_secret" }` in [cluster.dcf](cluster.dcf).
- Added `policies { ... }` and `security { ... }` hardening blocks.

## Try it

```bash
# Validate manifest and admission policies offline
mise exec -- desk validate stages/04-dial/cluster.dcf
mise exec -- desk policy check stages/04-dial/cluster.dcf

# Start a local dev secrets server + web UI (http://127.0.0.1:8200/ui)
mise exec -- dial server --dev

# In another terminal, store the secret (using --value-env so it never sits in shell history)
export DIAL_ADDR=http://127.0.0.1:8200
export DIAL_TOKEN=dev-root-token
APP_SECRET_VAL="$(mise exec -- dial gen --length 32)" \
  mise exec -- dial kv set app/signing_secret --value-env APP_SECRET_VAL
```

**Previous:** [← Stage 3 (`desk`)](../03-desk/README.md) · **Next:** [Stage 5 — Protect private access with `door` →](../05-door/README.md)
