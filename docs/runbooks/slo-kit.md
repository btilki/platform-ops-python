# Runbook — slo-kit

## Symptom

Compile fails or budget band looks wrong.

## Checks

1. `objective` in `(0, 1)` — `1.0` is rejected (zero error budget).
2. `sli.good` / `sli.total` must be instant-vector selectors; the compiler wraps `rate()[window]`.
3. `report`: consumed = `(1 - sli) / (1 - objective)`; remaining % = `(1 - consumed) × 100`.
4. At exactly 50% remaining, this CLI reports `normal` (see [ADR-0003](../adr/0003-multi-window-burn.md)).

Exit-code table: [operations](../operations.md#exit-codes).

## Rollback

Keep the previously generated `PrometheusRule` in Git. Do not edit recording rules by hand if `slo-kit` owns them.
