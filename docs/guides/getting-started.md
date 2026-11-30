# Getting started

Short path to run the three CLIs on your machine. System map: [architecture](../architecture.md). Day-2 flags and exit codes: [operations](../operations.md).

Optional background (tool roadmap only): [implementation plan](implementation-plan.md).

## Prerequisites

| Need | Notes |
|------|--------|
| Python | 3.12 or newer |
| Make | Root [`Makefile`](../../Makefile) |
| Optional | `cosign` on `PATH` only if you use `--require-signature` |

Local checks: `make help`, `make sync`, `make validate`, `make demo`, `make docs-check`. None of these deploy to a cluster.

## Install and run

```bash
git clone https://github.com/btilki/platform-ops-python.git
cd platform-ops-python
make sync          # creates .venv and installs the three commands
source .venv/bin/activate   # Windows: .venv\Scripts\activate
make validate      # ruff check, ruff format --check, mypy, pytest
make demo          # runs all three tools in dry-run
```

`make sync` installs the package in editable mode, so the commands `promotion-bot`, `slo-kit`, and `platform-tenant` are on your `PATH` inside the virtualenv.

Dry-run is the default. `--write` updates a local file. `--open-pr` (promotion only) calls the GitHub API. None of the commands talk to a Kubernetes cluster.

GitHub Actions ([`.github/workflows/ci.yml`](../../.github/workflows/ci.yml)) runs on push and pull request to `main`: `pip install -e ".[dev]"`, then the same Ruff check, Ruff format check, mypy, and pytest steps as `make validate`.

For `--open-pr`, set `PROMOTION_GITHUB_TOKEN`, and either pass `--repo owner/name` or set `PROMOTION_GITHUB_REPOSITORY`. Optional: `PROMOTION_GITHUB_API_URL` (defaults to `https://api.github.com`). Use `--path-in-repo` when the manifest path in Git differs from the local file path. See [`.env.example`](../../.env.example).

## Try each tool (dry-run)

Examples live under [`examples/`](../../examples/). Full command walkthroughs are also on the root [README](../../README.md).

**promotion-bot** — change one digest in memory (file on disk stays unchanged):

```bash
promotion-bot promote \
  --manifest examples/gitops/values-images.yaml \
  --service frontend \
  --digest sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa \
  --from-env staging --to-env prod
```

**slo-kit** — compile burn rules; report budget from a measured ratio:

```bash
slo-kit compile --spec examples/slo/boutique.yaml --stdout
```

```bash
slo-kit report --sli 0.9992 --objective 0.999
```

**platform-tenant** — render five objects to stdout:

```bash
platform-tenant render --config examples/tenant/payments.yaml
```

## Suggested reading order

1. Example YAML under `examples/` — that is the input.
2. Run the matching command above and look at the output.
3. Open the matching `cli.py` and follow the function.
4. Open the helper it calls (`digest.py`, `budget.py`, or `render.py`).
5. Open the test — the test is the specification.

Next: how outputs enter Git → [deployment](deployment.md). Day-2: [operations](../operations.md). Failures: [runbooks](../runbooks/README.md).
