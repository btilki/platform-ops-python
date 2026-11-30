# Architecture

## Context and goals

This repository is a **Python CLI reference** for platform ops work that usually sits beside GitOps and SRE platforms. It ships three small commands: `promotion-bot`, `slo-kit`, and `platform-tenant`.

They check inputs and print (or write) YAML that Git and Argo CD would use later. They do **not** deploy. There is no `kubectl apply`, no Argo CD sync from Python, and no cloud provisioner. Dry-run is the default. `--write` changes a local file. `--open-pr` (promotion only) calls the GitHub API.

The Boutique platforms already show Terraform, GitOps, and Kubernetes configuration on [EKS](https://github.com/btilki/boutique-eks-gitops), [AKS](https://github.com/btilki/boutique-aks-devsecops), and [GKE](https://github.com/btilki/boutique-gke-sre). This package adds complementary CLIs inspired by those patterns. It does not run those clusters.

Status: **alpha** library and CLI set (see `version` in `pyproject.toml`). Honesty here means what the commands do and do not do—not a torn-down cloud stack.

## System overview

| CLI | Job | Typical input | Typical output |
|-----|-----|---------------|----------------|
| `promotion-bot` | Update one image digest in a GitOps values file | Manifest + `sha256:` digest + adjacent env path | Updated YAML (stdout, `--write`, or GitHub PR) |
| `slo-kit` | Turn an SLO spec into burn alerts; report error budget | Short SLO YAML, or a measured success ratio | `PrometheusRule` YAML, or a budget band |
| `platform-tenant` | Render a tenant pack | Short tenant YAML | Namespace, ResourceQuota, LimitRange, default-deny NetworkPolicy, Argo CD AppProject |

```mermaid
flowchart LR
  CI[CI build and sign] --> PB[promotion-bot]
  PB -->|digest change| Git[GitOps repository]
  Git --> Argo[Argo CD]
  SK[slo-kit] -->|PrometheusRule| Prom[Prometheus]
  PT[platform-tenant] -->|tenant YAML| Git
```

Argo CD (or another GitOps reconciler outside this package) is what applies cluster state from Git. These CLIs stop at Git-facing artifacts.

## How the pieces fit

```text
src/platform_ops/
  promotion/     promotion-bot
  slo/           slo-kit
  tenant/        platform-tenant
examples/        inputs you can run immediately
tests/           what must pass and what must fail
docs/adr/        why Python, why ruamel.yaml, why these burn windows
docs/runbooks/   what to check when a command exits non-zero
```

Each tool is a Typer CLI. Inputs are checked with Pydantic. Logs are JSON on stderr.

| Concern | Where it lives |
|---------|----------------|
| Digest shape and adjacent promotion | `src/platform_ops/promotion/` · [ADR-0002](adr/0002-ruamel-yaml.md) |
| Multi-window burn and budget bands | `src/platform_ops/slo/` · [ADR-0003](adr/0003-multi-window-burn.md) |
| Tenant validation and render | `src/platform_ops/tenant/` |
| Stable exit codes | `src/platform_ops/exceptions.py` · [operations](operations.md) |
| Language choice | [ADR-0001](adr/0001-python-not-go.md) |

## Data flow

### promotion-bot

1. Load a GitOps values file (Boutique-style `images.<service>.digest`).
2. Accept only `sha256:` plus 64 hex characters. `:latest` is an error.
3. Allow only adjacent paths: `dev → staging` or `staging → prod`.
4. Optionally gate on Trivy JSON (fixable HIGH/CRITICAL) and optional `cosign verify`.
5. Print YAML, write locally (`--write`), or open a GitHub PR (`--open-pr`).

Round-trip YAML uses `ruamel.yaml` so comments and key order stay stable for reviewable diffs ([ADR-0002](adr/0002-ruamel-yaml.md)).

### slo-kit

1. `compile` reads a short SLO YAML (`objective`, `sli.good`, `sli.total`) and emits a `PrometheusRule` with default multi-window burn pairs ([ADR-0003](adr/0003-multi-window-burn.md)).
2. `report` does **not** query Prometheus. You pass a measured success ratio; the CLI prints remaining error budget and a band (`normal` / `cautious` / `freeze` / `sev2`).

### platform-tenant

1. Load and validate a tenant document (DNS-1123 name; refuse reserved names such as `kube-system` and `argocd`).
2. Render five objects to stdout or `--write --out <dir>`.
3. `spec.argocd.sourcePath` is accepted on input for later App-of-Apps wiring; it is **not** written into the rendered `AppProject` today (only `repoURL` and `destServer` are).

## Why smaller, explicit CLIs

Similar tools already exist (Argo CD Image Updater, Renovate, Sloth, Crossplane). These three stay smaller and explicit so an operator can follow the code path from example YAML → CLI → helper → test. Design notes: [ADRs](adr/0001-python-not-go.md). Day-2: [operations](operations.md). Failure checks: [runbooks](runbooks/README.md).

## Non-goals

- Recreating Terraform with boto3, the Azure SDK, or `gcloud`
- A web UI, a Django app, or a pandas dashboard
- A Kubernetes operator (a later controller could read the same tenant YAML; hot-path controllers fit Go better — [ADR-0001](adr/0001-python-not-go.md))
- Wrappers that only shell out to `kubectl` or Helm
- Claiming that this package syncs Argo CD or runs the Boutique clusters

## Related reading

- Try locally: [getting started](guides/getting-started.md)
- How outputs enter Git: [deployment](guides/deployment.md)
- Controls and tokens: [security](security.md)
- Tool roadmap (slim): [implementation plan](guides/implementation-plan.md)
