# Runbooks

Short checks when a CLI exits non-zero or the output looks wrong. Day-2 overview: [operations](../operations.md). Exit codes: [operations — Exit codes](../operations.md#exit-codes).

| Runbook | Use when |
|---------|----------|
| [promotion-bot](promotion-bot.md) | Digest refused, Trivy/cosign gate, `--open-pr` failed |
| [slo-kit](slo-kit.md) | Compile failed or budget band looks wrong |
| [platform-tenant](platform-tenant.md) | Render refused a name or YAML was unexpected |

Local health: `make validate` and `make demo` from the repo root.
