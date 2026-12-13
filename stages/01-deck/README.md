# Stage 1 — Start Simple with `deck`

**Tools used:** `deck` (1 tool, 1 file)

You don't need containers, secrets servers, or IaC to start using the 17robots suite. Start by replacing a `Makefile` or `justfile` with a tiny [deck.dcf](deck.dcf) to run and test [`app/server.py`](../../app/server.py).

## Try it

```bash
cd stages/01-deck

# See the available recipes
mise exec -- deck list

# Run the unit tests (default recipe — `deck test` works as shorthand too)
mise exec -- deck run

# Run the app locally on http://127.0.0.1:8080
mise exec -- deck dev
```

## What you got
- Typed, schema-checked task definitions (`//@schema $deck/deck.schema.dcf`) with `dcf lsp` autocomplete.
- Shell tab-completion for your recipe names via `eval "$(deck completions bash)"`.
- Zero daemon or server needed.

**Next:** [Stage 2 — Package the app with `draw` →](../02-draw/README.md)
