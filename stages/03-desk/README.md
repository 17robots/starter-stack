# Stage 3 — Run & Health-Check the App with `desk`

**Tools used:** `deck` + `draw` + **`desk`**

Now that you have a container image, give it a single-binary orchestrator. [cluster.dcf](cluster.dcf) declares replicas, ports, environment variables, and HTTP `/healthz` checks in ~25 lines — no Kubernetes YAML sprawl.

## What was added
- [cluster.dcf](cluster.dcf): minimal `desk` workload manifest for `starter-app`.

## Try it

```bash
# Validate the manifest offline
mise exec -- desk validate stages/03-desk/cluster.dcf

# Start a local dev control plane + web console (auto-enables /ui)
mise exec -- desk server --dev

# In another terminal, apply the manifest
mise exec -- desk apply stages/03-desk/cluster.dcf
```

Open `http://127.0.0.1:7443/ui` to see the workload, live streaming logs, and scale/rollout controls in Simple or Full mode.

**Previous:** [← Stage 2 (`draw`)](../02-draw/README.md) · **Next:** [Stage 4 — Add secrets with `dial` →](../04-dial/README.md)
