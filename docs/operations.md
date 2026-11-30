# Operations

Day-2 guide for operators who run the three CLIs. Symptom-level checks live under [`docs/runbooks/`](runbooks/README.md).

Related: [architecture](architecture.md) · [security](security.md) · [deployment](guides/deployment.md) · [getting started](guides/getting-started.md).

## Day-2 overview

| Topic | How it works |
|-------|----------------|
| Who deploys | **Nobody in this package.** Git + Argo CD (outside) apply cluster state |
| Default mode | Dry-run — stdout only |
| Local change | `--write` (and for tenants, `--out <dir>`) |
| Remote Git change | `promotion-bot --open-pr` only — GitHub API, not the cluster |
| Verify package health | `make sync` → `make validate` → `make demo` → `make docs-check` |

**Daily rhythm:** Prepare inputs under `examples/` or your GitOps tree → run dry-run → review the YAML → `--write` or `--open-pr` when ready → let humans merge → let Argo CD reconcile.

## When to use `--write` and `--open-pr`

| Flag | Use when | Do not use when |
|------|----------|-----------------|
| (none) | You want to inspect output first | — |
| `--write` | You own a local checkout and will commit yourself | You expected a PR or a cluster change |
| `--open-pr` | You want a GitHub PR with the digest change | Token/repo env is missing; you only needed stdout |

`--open-pr` needs `PROMOTION_GITHUB_TOKEN`, and either `--repo owner/name` or `PROMOTION_GITHUB_REPOSITORY`. Optional: `PROMOTION_GITHUB_API_URL` (defaults to `https://api.github.com`). Use `--path-in-repo` when the manifest path in Git differs from the local file path. See [`.env.example`](../.env.example) and [promotion-bot runbook](runbooks/promotion-bot.md).

## Exit codes

All three CLIs map `platform_ops.exceptions` types to stable exit codes (`src/platform_ops/exceptions.py`):

| Code | Meaning | Typical cause |
| --- | --- | --- |
| 0 | Success | Dry-run completed, or write/PR succeeded |
| 1 | General error | Unexpected `PlatformOpsError` base case |
| 2 | Validation | Bad flags, missing file, invalid YAML shape, invalid digest, `--require-signature` without `--image`, missing `--repo` / `PROMOTION_GITHUB_REPOSITORY` for `--open-pr` |
| 3 | Policy | Adjacent promotion refused, Trivy/cosign verify failed, reserved tenant name |
| 4 | Integration | Missing `cosign`, cosign verify timeout, missing `PROMOTION_GITHUB_TOKEN` for `--open-pr`, upstream API failure |

For `--open-pr` only: missing `--repo` / `PROMOTION_GITHUB_REPOSITORY` is exit **2** (validation), not 4.

## Failure modes (short)

| Area | What usually went wrong | Runbook |
|------|-------------------------|---------|
| promotion-bot | Bad digest, skipped staging, Trivy/cosign, PR env | [promotion-bot](runbooks/promotion-bot.md) |
| slo-kit | `objective` = 1.0, bad selectors, budget math surprise | [slo-kit](runbooks/slo-kit.md) |
| platform-tenant | Invalid or reserved name; expecting apply | [platform-tenant](runbooks/platform-tenant.md) |

## Rollback

| Situation | Action |
|-----------|--------|
| Bad digest merged | Revert the GitOps PR. Argo CD remains the reconciler. Do not `kubectl set image`. |
| Bad PrometheusRule | Keep the previous rule in Git; regenerate with `slo-kit` rather than hand-editing if the tool owns the file. |
| Bad tenant pack | Remove or revert the tenant YAML in Git and let Argo CD prune, or delete the namespace only after the AppProject is gone. |

## Local and CI checks

| Check | Command / place |
|-------|-----------------|
| Lint, types, tests | `make validate` |
| Dry-run all three tools | `make demo` |
| Docs tree | `make docs-check` |
| CI on push/PR to `main` | [`.github/workflows/ci.yml`](../.github/workflows/ci.yml) — same Ruff / mypy / pytest path as `make validate` |
