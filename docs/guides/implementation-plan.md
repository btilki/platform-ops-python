# Implementation plan (slim)

Optional background: **how the toolkit is sequenced**. This is not an install guide and not a cloud setup ledger.

| Need | Go here |
|------|---------|
| Why a choice was made | [ADRs](../adr/0001-python-not-go.md) |
| What the system is | [architecture](../architecture.md) · [security](../security.md) |
| How to run locally | [getting started](getting-started.md) |
| How outputs enter Git | [deployment](deployment.md) |

## Goal

Ship three **explicit Python CLIs** for platform ops workflows where:

- Digests, SLO burn rules, and tenant YAML are easy to review in Git.
- Dry-run is the default; nothing talks to the cluster from Python.
- Operators can follow example → CLI → helper → test without a large platform binary.

## Done means (alpha)

For the current alpha library:

1. `promotion-bot`, `slo-kit`, and `platform-tenant` install via `make sync` and appear as console scripts.
2. `make validate` passes (Ruff, mypy strict, pytest with coverage gate).
3. `make demo` exercises dry-run paths for all three tools.
4. Docs describe non-goals honestly: no deploy, no cloud provisioner, no claim to operate Boutique clusters.

## Phase map → docs and code

| Phase | What it delivered | Where to look |
|------:|-------------------|---------------|
| 1 | Package skeleton, three Typer entry points | `pyproject.toml` · `src/platform_ops/` |
| 2 | Digest promotion + ruamel round-trip | `promotion/` · [ADR-0002](../adr/0002-ruamel-yaml.md) |
| 3 | SLO compile + error-budget report | `slo/` · [ADR-0003](../adr/0003-multi-window-burn.md) |
| 4 | Tenant render (five objects) | `tenant/` |
| 5 | Examples, tests, CI, Makefile demo | `examples/` · `tests/` · `.github/workflows/ci.yml` |
| 6 | Docs spine (pillars, guides, runbooks) | `docs/` · [architecture](../architecture.md) |

There is **no** Terraform/GKE/AKS setup topic series in this repository. Rebuild a Boutique platform from its own setup guides if you need a cluster.

## Scope reminder

**In:** Python 3.12+ CLIs, dry-run defaults, optional `--write` / `--open-pr`, local validate/demo, GitHub Actions for package quality.

**Out:** Cloud landing zones, Argo CD sync from Python, Kubernetes operators (unless added later under [ADR-0001](../adr/0001-python-not-go.md)), web UIs.

More: [architecture — non-goals](../architecture.md#non-goals) · [security — not claimed](../security.md#what-is-intentionally-not-claimed).

## How to read this repo

1. Skim [README](../../README.md) → [architecture](../architecture.md) → [security](../security.md).
2. Run [getting started](getting-started.md).
3. Open ADRs for decisions you care about.
4. Use this page only if you want the **phase story** behind the toolkit.
