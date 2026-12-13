# Stage 2 — Package the App with `draw`

**Tools used:** `deck` + **`draw`**

Once the app runs locally, package it reproducibly into a non-root OCI image with a 15-line [app.image.dcf](app.image.dcf) — no Dockerfile quirks or shell-quoting traps.

## What was added
- [app.image.dcf](app.image.dcf): declares the base image, non-root user (`65532:65532`), copied file, exposed port, and command.

## Try it

```bash
# Validate the recipe and inspect its content hash
mise exec -- draw validate stages/02-draw/app.image.dcf

# Build the OCI image locally
mise exec -- draw build stages/02-draw/app.image.dcf
```

*(Need a VM image instead of a container? `draw` uses the exact same recipe format with `target = qemu` or `target = do_image`.)*

**Previous:** [← Stage 1 (`deck`)](../01-deck/README.md) · **Next:** [Stage 3 — Run the workload with `desk` →](../03-desk/README.md)
