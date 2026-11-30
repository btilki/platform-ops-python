# Deployment

How CLI **outputs** enter Git so Argo CD (or another reconciler) can apply them. This page is **not** “deploy the Python package to a cluster.”

**These tools do not deploy.** Dry-run is default. `--write` is local disk. `--open-pr` is GitHub API only. **CI never deploys** from this repository’s GitHub Actions workflow—it runs `make validate` equivalents only.

More detail: [architecture](../architecture.md) · [operations](../operations.md) · [security](../security.md). Local loop: [getting started](getting-started.md).

## Paths into Git

| CLI | Artifact | How it usually lands in Git |
|-----|----------|-----------------------------|
| `promotion-bot` | Updated `images.<service>.digest` in a values file | Human commit after `--write`, or `--open-pr` |
| `slo-kit compile` | `PrometheusRule` YAML | Commit the generated file into the monitoring/GitOps path your platform expects |
| `platform-tenant render` | Namespace / quota / LimitRange / NetworkPolicy / AppProject | `--write --out <dir>`, then commit `tenant.yaml` |

Argo CD (outside this package) reconciles after merge. This repository does not call `argocd` or `kubectl`.

## Promotion model (digest)

Inspired by Boutique digest-only GitOps (for example [boutique-gke-sre](https://github.com/btilki/boutique-gke-sre) and its `manifest-digest-pr` workflow). The maintainable CLI shape is `promotion-bot`:

1. Build, scan, and sign the image in your pipeline (outside this package).
2. Run `promotion-bot promote` with a `sha256:` digest and an adjacent path (`dev → staging` or `staging → prod`).
3. Optionally pass `--trivy-json` and `--require-signature`.
4. Review dry-run output; then `--write` or `--open-pr`.
5. Merge the GitOps change; let Argo CD reconcile.

Do **not** skip staging with `dev → prod`. Do **not** use `:latest`. Do **not** `kubectl set image` to “finish” a promotion.

## SLO rules and tenant packs

1. Generate with `slo-kit compile` or `platform-tenant render` (dry-run first).
2. Commit YAML through normal review.
3. Let the platform’s GitOps path apply monitoring rules or tenant objects.

`slo-kit report` is a local budget calculation from a measured ratio. It does not query Prometheus and does not write cluster state.

## Validation before you merge

| Check | Where |
|-------|--------|
| Package quality | `make validate` · CI workflow |
| Dry-run demos | `make demo` · [getting started](getting-started.md) |
| Docs spine | `make docs-check` |
| Promotion refusals | [promotion-bot runbook](../runbooks/promotion-bot.md) |
| Compile / budget | [slo-kit runbook](../runbooks/slo-kit.md) |
| Tenant names | [platform-tenant runbook](../runbooks/platform-tenant.md) |

## What this guide does not cover

- Building EKS / AKS / GKE landing zones (see the Boutique sibling repos)
- Argo CD bootstrap or ApplicationSet authoring inside this package
- Live cluster cutover or teardown
