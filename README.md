# platform-ops-python

[![Python](https://img.shields.io/badge/python-%3E%3D3.12-blue.svg)](https://www.python.org/)
[![CI](https://github.com/btilki/platform-ops-python/actions/workflows/ci.yml/badge.svg)](https://github.com/btilki/platform-ops-python/actions/workflows/ci.yml)
[![License](https://img.shields.io/badge/license-Apache%202.0-blue.svg)](LICENSE)
[![Maturity](https://img.shields.io/badge/maturity-alpha-lightgrey.svg)](pyproject.toml)

## What this is

A **Python CLI reference** for platform ops: three small commands for GitOps digests, SLO burn rules, and tenant YAML. They check inputs and print (or write) artifacts that Git and Argo CD would use later.

They do **not** deploy anything. There is no `kubectl apply`, no Argo CD sync from Python, and no cloud provisioner. Dry-run is the default. `--write` changes a local file. `--open-pr` (promotion only) opens a GitHub PR.

The Boutique platforms already show Terraform, GitOps, and Kubernetes configuration on [EKS](https://github.com/btilki/boutique-eks-gitops), [AKS](https://github.com/btilki/boutique-aks-devsecops), and [GKE](https://github.com/btilki/boutique-gke-sre). This repository adds complementary Python CLIs inspired by those platforms' GitOps, SLO, and tenant patterns. It does not run those clusters.

Author: [Birol Tilki](https://www.linkedin.com/in/birol-tilki-48731326/)

| Aspect | Detail |
| --- | --- |
| Language | Python 3.12+ |
| Tools | `promotion-bot`, `slo-kit`, `platform-tenant` |
| Default | Dry-run. Local disk unchanged unless `--write`; `--open-pr` opens a GitHub PR only |
| Does not | `kubectl apply`, create cloud networks, or replace Argo CD |
| Check | `make sync` → `make validate` → `make demo` |

```mermaid
flowchart LR
  CI[CI build and sign] --> PB[promotion-bot]
  PB -->|digest change| Git[GitOps repository]
  Git --> Argo[Argo CD]
  SK[slo-kit] -->|PrometheusRule| Prom[Prometheus]
  PT[platform-tenant] -->|tenant YAML| Git
```

| Command | Role it supports | What you give it | What you get |
| --- | --- | --- | --- |
| `promotion-bot` | DevOps | A GitOps values file and a `sha256:` digest | The same file with one digest updated. `:latest` is refused. |
| `slo-kit` | SRE | A short SLO YAML, or a measured success ratio | Prometheus burn-rate alerts, or remaining error budget |
| `platform-tenant` | Platform | A short tenant YAML | Namespace, ResourceQuota, LimitRange, default-deny NetworkPolicy, Argo CD AppProject |

Similar tools already exist (Argo CD Image Updater, Renovate, Sloth, Crossplane). These three are smaller and explicit, so a reader can follow the code. Design notes and runbooks are in [docs](docs/architecture.md).

---

## At a glance

The infographic summarizes **`promotion-bot`**, **`slo-kit`**, and **`platform-tenant`**. It does not run `kubectl apply` or call Argo CD from Python. **Git PR → Argo CD** means merge GitOps; Argo CD reconciles. Commands are in sections 1–3 (`promotion-bot`, `slo-kit`, `platform-tenant`), [Non-goals](#non-goals), and [docs](docs/architecture.md).

![Platform Ops Python — CLI overview](assets/images/platform-ops-python-cli-infographic.png)

*`promotion-bot` · `slo-kit` · `platform-tenant` — digest PRs, PrometheusRule YAML, tenant render. Footer **Promote in Git → Argo CD reconciles**; these CLIs do not deploy.*

Diagram catalog: [`assets/images/README.md`](assets/images/README.md).

---

## Proof

This is an alpha library and CLI set—not a lived cloud platform. Proof is package quality and dry-run demos:

| Where | What runs |
|-------|-----------|
| CI on push/PR to `main` | Ruff check, Ruff format check, mypy, pytest ([workflow](.github/workflows/ci.yml)) |
| Local | `make sync` → `make validate` → `make demo` · `make docs-check` |

---

## Where to start

| I want to… | Read |
|------------|------|
| Understand the project in ~10 minutes | This README → [architecture](docs/architecture.md) → [Proof](#proof) → [ADR-0001](docs/adr/0001-python-not-go.md) |
| Review design and controls | [architecture](docs/architecture.md) · [security](docs/security.md) · [deployment](docs/guides/deployment.md) · [ADRs](docs/adr/0001-python-not-go.md) |
| Try locally | [getting-started](docs/guides/getting-started.md) · `make sync` → `validate` → `demo` · [runbooks](docs/runbooks/README.md) |

Skim = what and why. Design review = decisions and limits. Try locally = install and dry-run.

Phase story (optional): [implementation plan](docs/guides/implementation-plan.md).

## Documentation map

| Topic | Entry |
|-------|--------|
| Architecture | [`docs/architecture.md`](docs/architecture.md) |
| Security | [`docs/security.md`](docs/security.md) |
| Operations | [`docs/operations.md`](docs/operations.md) |
| Decisions | [`docs/adr/`](docs/adr/0001-python-not-go.md) |
| Guides | [`docs/guides/getting-started.md`](docs/guides/getting-started.md) · [`docs/guides/deployment.md`](docs/guides/deployment.md) |
| Implementation plan | [`docs/guides/implementation-plan.md`](docs/guides/implementation-plan.md) |
| Runbooks | [`docs/runbooks/`](docs/runbooks/README.md) |

---

## 1. promotion-bot — change one image digest in Git

**Problem.** In [boutique-gke-sre](https://github.com/btilki/boutique-gke-sre), images are pinned by digest (`sha256:...`), not by a floating tag such as `:latest`. The [`manifest-digest-pr`](https://github.com/btilki/boutique-gke-sre/blob/main/.github/workflows/manifest-digest-pr.yml) workflow updates `values-images.yaml` with an inline Python block today. `promotion-bot` is that logic as a maintainable CLI (digest rules, Trivy gate, optional cosign, optional `--open-pr`). Argo CD is still the only reconciler that applies cluster state from Git.

**Input.** [`examples/gitops/values-images.yaml`](examples/gitops/values-images.yaml):

```yaml
images:
  frontend:
    repository: europe-west1-docker.pkg.dev/boutique-gke/boutique/frontend
    digest: sha256:50ca57c5...
```

**What the code does**, in `src/platform_ops/promotion/cli.py` (`promote`):

1. `normalize_digest` accepts only `sha256:` plus 64 hex characters. `:latest` is an error.
2. `assert_adjacent_promotion` allows only `dev → staging` or `staging → prod`. It refuses `dev → prod`.
3. The YAML is loaded with `ruamel.yaml`, so comments stay in the file. A dump that rewrites the whole file would make a noisy Git diff.
4. `update_service_digest` changes only `images.<service>.digest`.
5. If you pass a Trivy JSON report, fixable HIGH or CRITICAL findings stop the run.
6. It prints the new YAML. The file on disk stays unchanged unless you add `--write`.

Optional `--require-signature` runs `cosign verify <image>@<digest>`. You need `cosign` on `PATH`, `--image` set to the image repository (not the digest alone), and whatever trust material your registry expects (keys, Fulcio/Rekor, or policy files on the cosign default path). Omitting `--image` with `--require-signature` is exit code 2. A verify failure is exit code 3; a missing `cosign` binary or verify timeout is exit code 4.

Optional `--open-pr` opens a GitHub pull request with `PROMOTION_GITHUB_TOKEN` (or a GitHub App installation token), `--repo owner/name` or `PROMOTION_GITHUB_REPOSITORY`, and optional `PROMOTION_GITHUB_API_URL`. When the manifest path inside the Git repo differs from the local path, pass `--path-in-repo gitops/apps/boutique/values-images.yaml`. See [docs/runbooks/promotion-bot.md](docs/runbooks/promotion-bot.md).

**Try it.**

```bash
promotion-bot promote \
  --manifest examples/gitops/values-images.yaml \
  --service frontend \
  --digest sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa \
  --from-env staging --to-env prod
```

Open the values file afterwards. The digest is still the old one. That is dry-run.

To refuse a bad promotion, change `--from-env` to `dev`. The command exits with an error because `dev → prod` skips staging.

To refuse a digest when Trivy reports a fixable HIGH finding:

```bash
promotion-bot promote \
  --manifest examples/gitops/values-images.yaml \
  --service frontend \
  --digest sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa \
  --from-env staging --to-env prod \
  --trivy-json examples/gitops/trivy-blocked.json
```

**Read next.** `src/platform_ops/promotion/digest.py`, then `policy.py`, then `tests/promotion/test_promotion.py`.

---

## 2. slo-kit — SLO spec to alerts, and error budget

**Problem.** [boutique-gke-sre](https://github.com/btilki/boutique-gke-sre/blob/main/docs/sre/slos/catalog.md) defines browse at 99.9% and checkout at 99.95%, plus burn-rate alerts. Hand-written alert YAML drifts when every service copies it. This tool generates the Prometheus rules from a short spec, and it can say how much error budget is left.

**Input.** [`examples/slo/boutique.yaml`](examples/slo/boutique.yaml):

- `objective: 0.999` means 99.9%. The value `1.0` is rejected, because then the error budget is zero.
- `sli.good` and `sli.total` are PromQL selectors: good events over all events.

**`compile`** prints a `PrometheusRule`. For each SLO it writes four multi-window burn pairs by default (5m+1h at 14.4×, 30m+6h at 6×, 2h+1d at 3×, 6h+3d at 1×). Both windows in a pair must burn before the alert fires. That is the multi-window burn-rate pattern from the [Google SRE workbook](https://sre.google/workbook/alerting-on-slos/), the same idea as the GKE catalog.

```bash
slo-kit compile --spec examples/slo/boutique.yaml --stdout
```

**`report`** does not query Prometheus. You pass the measured success ratio:

```bash
slo-kit report --sli 0.9992 --objective 0.999
```

`0.9992` means 99.92% of requests succeeded. The objective is 99.9%, so the allowed failure is 0.1%. The code computes how much of that allowance is already used, then prints a band. The bands follow the same thresholds as the [GKE error-budget policy](https://github.com/btilki/boutique-gke-sre/blob/main/docs/sre/error-budget-policy.md); at exactly 50% remaining this CLI reports `normal`, while the GKE doc wording uses **>50%** for that band.

| Remaining budget | Band | Meaning |
| --- | --- | --- |
| 50% or more | `normal` | Ship as usual |
| 25% up to 50% | `cautious` | Fewer risky changes |
| under 25% | `freeze` | Reliability work first |
| 0% | `sev2` | Budget exhausted |

**Read next.** `src/platform_ops/slo/budget.py` (the math), then `compile.py`, then `tests/slo/test_slo.py`.

---

## 3. platform-tenant — one short file, five Kubernetes objects

**Problem.** A team asks for a namespace. Writing Namespace, quota, limits, network policy, and an Argo CD project by hand drifts. This CLI renders those objects. It does not apply them. Git stays the source of truth.

**Input.** [`examples/tenant/payments.yaml`](examples/tenant/payments.yaml): name `payments`, team `checkout`, environment `staging`, a quota, and an Argo CD repository URL. `spec.argocd.sourcePath` is accepted on the Tenant document for later App-of-Apps wiring; it is **not** written into the rendered `AppProject` today (only `repoURL` and `destServer` are).

**What the code does:**

1. `load_tenant` checks the YAML. The name must be a DNS label (`payments`, not `Payments`).
2. `assert_not_reserved` refuses names such as `kube-system` and `argocd`. Exit code 3 means policy refused the name.
3. `render_tenant` prints five objects: Namespace, ResourceQuota, LimitRange, a default-deny NetworkPolicy (DNS to `kube-system` is the only egress), and an Argo CD `AppProject` limited to that namespace.
4. Without `--write`, it only prints.

```bash
platform-tenant render --config examples/tenant/payments.yaml
```

`--write --out /tmp/payments` writes `/tmp/payments/tenant.yaml`. You would commit that file. You would not run `kubectl apply` from this tool.

**Read next.** `src/platform_ops/tenant/models.py`, then `render.py`, then `tests/tenant/test_tenant.py`.

---

## How the code is organized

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

Each tool is a [Typer](https://typer.tiangolo.com/) CLI. YAML and numbers are checked with [Pydantic](https://docs.pydantic.dev/). Logs are JSON on stderr.

A useful reading order, one tool at a time:

1. Read the example YAML under `examples/`. That is the input.
2. Run the command in this README and look at the output.
3. Open the matching `cli.py` and follow the function.
4. Open the helper it calls (`digest.py`, `budget.py`, or `render.py`).
5. Open the test. The test is the specification.

`make validate` runs Ruff (`check` and `format --check`), mypy in strict mode, and pytest. Coverage is gated at 80%. Install detail: [getting started](docs/guides/getting-started.md).

---

## Non-goals

- Recreating Terraform with boto3, the Azure SDK, or `gcloud`
- A web UI, a Django app, or a pandas dashboard
- A Kubernetes operator. A later controller could read the same tenant YAML. Hot-path controllers are a better fit for Go.
- Wrappers that only shell out to `kubectl` or Helm

---

## Scope and limits

Alpha package (see `version` in `pyproject.toml`). Companion CLIs for GitOps / SRE / tenant workflows—not a cloud platform reference and not a lived cluster.

**CI** validates the Python package; it does not deploy. Operators promote digests and commit generated YAML through Git. More: [architecture](docs/architecture.md) · [security](docs/security.md).

## License

Apache License 2.0. See [LICENSE](LICENSE). Security reporting: [SECURITY.md](SECURITY.md) → [docs/security.md](docs/security.md). Local loop: `make sync` → `make validate` → `make docs-check`.
