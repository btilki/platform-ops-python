# Security

How to read this page:

- **In the repo** — you can open a file and verify it.
- **Design intent** — expected operator practice when you wire these CLIs into a real GitOps path.

Related: [architecture](architecture.md) · [operations](operations.md) · [ADR-0002](adr/0002-ruamel-yaml.md) (reviewable YAML diffs).

## Reporting vulnerabilities

If you discover a security issue, please report it responsibly. Do not open public issues for exploitable vulnerabilities.

**Contact:** Open a private security advisory on GitHub or email btilki@gmail.com.

## Threat posture

**In the repo:** These tools are local (or CI) CLIs. Default is dry-run. They do not hold cluster credentials, do not call the Kubernetes API, and do not sync Argo CD.

**Design intent:** Treat Git as the deploy authority. Scan and sign images before a digest lands in Git. Prefer a short-lived GitHub App token over a long-lived PAT for `--open-pr`.

## Identity and access

### In the repo

| Control | Where |
|---------|--------|
| No cluster apply from Python | All three CLIs; see [architecture](architecture.md) |
| Dry-run by default; `--write` and `--open-pr` are explicit | CLI flags |
| GitHub token only via environment for `--open-pr` | `PROMOTION_GITHUB_TOKEN`; optional `PROMOTION_GITHUB_REPOSITORY`, `PROMOTION_GITHUB_API_URL` — [`.env.example`](../.env.example) |
| No secrets committed in fixtures | `examples/`, tests |

`promotion-bot --open-pr` needs a GitHub token or GitHub App installation token with `contents:write` and `pull_requests:write` on the GitOps repository. Prefer a GitHub App over a PAT.

Missing `--repo` / `PROMOTION_GITHUB_REPOSITORY` is exit **2**. Missing token is exit **4**. See [operations](operations.md#exit-codes).

### Design intent

- Scope the token to the GitOps repo only.
- Keep `--path-in-repo` accurate when the local path differs from the path inside Git.
- Do not put tokens in Git or CI logs.

## Supply chain

### In the repo

| Control | Where |
|---------|--------|
| Digest-only images — `:latest` is a validation error | `promotion-bot` · `src/platform_ops/promotion/` |
| Adjacent promotion only (`dev → staging`, `staging → prod`) | Promotion policy |
| Optional Trivy JSON gate (fixable HIGH/CRITICAL) | `--trivy-json` |
| Optional cosign verify | `--require-signature` + `--image` |
| Round-trip YAML so GitOps diffs stay reviewable | `ruamel.yaml` · [ADR-0002](adr/0002-ruamel-yaml.md) |
| CI: same gates as `make validate` | [`.github/workflows/ci.yml`](../.github/workflows/ci.yml) |
| Local quality gates | `make validate` (Ruff, mypy, pytest) |

### Design intent

- Run Trivy (and signing) in the image pipeline **before** promotion-bot updates Git.
- Keep cosign trust material outside this package; the CLI only invokes `cosign verify` when asked.
- Commit rendered tenant YAML and PrometheusRule YAML through normal review—not `kubectl apply` from a laptop.

## Secrets and credentials

| Kind | Expected |
|------|----------|
| Cluster kubeconfig | **Not used** by these CLIs |
| Cloud provider keys | **Not used** by these CLIs |
| `PROMOTION_GITHUB_TOKEN` | Required only for `--open-pr` |
| Registry credentials for cosign | Operator-provided outside this repo when `--require-signature` is set |

## What is intentionally not claimed

- That this package authenticates to Kubernetes or Argo CD
- That Trivy or cosign run unless you pass the related flags (and have the tools configured)
- That `--open-pr` replaces branch protection, CODEOWNERS, or required reviews in the GitOps repo
- A formal vulnerability SLA beyond responsible disclosure above
- That sibling Boutique platforms are operated by this Python package

Day-2 failure modes: [operations](operations.md) · [runbooks](runbooks/README.md).
