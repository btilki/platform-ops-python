PYTHON ?= python3
VENV ?= .venv
PY := $(VENV)/bin/python
PIP := $(VENV)/bin/pip

.PHONY: help sync lint fmt typecheck test validate demo docs-check clean

help:
	@echo "Targets:"
	@echo "  make sync       - create .venv and install package + dev deps"
	@echo "  make validate   - ruff check/format --check, mypy, pytest"
	@echo "  make demo       - dry-run all three CLIs"
	@echo "  make docs-check - verify docs tree, ADRs, runbooks, examples, assets"
	@echo "  make lint fmt typecheck test clean - see Makefile"

sync:
	$(PYTHON) -m venv $(VENV)
	$(PIP) install -U pip
	$(PIP) install -e ".[dev]"

lint:
	$(VENV)/bin/ruff check src tests
	$(VENV)/bin/ruff format --check src tests

fmt:
	$(VENV)/bin/ruff check --fix src tests
	$(VENV)/bin/ruff format src tests

typecheck:
	$(VENV)/bin/mypy

test:
	$(VENV)/bin/pytest

validate: lint typecheck test

demo:
	$(VENV)/bin/promotion-bot promote \
		--manifest examples/gitops/values-images.yaml \
		--service frontend \
		--digest sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa \
		--from-env staging \
		--to-env prod
	$(VENV)/bin/slo-kit compile --spec examples/slo/boutique.yaml --stdout
	$(VENV)/bin/slo-kit report --sli 0.9992 --objective 0.999
	$(VENV)/bin/platform-tenant render --config examples/tenant/payments.yaml

docs-check:
	@echo "==> root + pillars"
	@test -f README.md
	@test -f LICENSE
	@test -f Makefile
	@test -f pyproject.toml
	@test -f SECURITY.md
	@test -f docs/architecture.md
	@test -f docs/security.md
	@test -f docs/operations.md
	@echo "==> guides (no cloud setup ledger)"
	@test -f docs/guides/getting-started.md
	@test -f docs/guides/deployment.md
	@test -f docs/guides/implementation-plan.md
	@test ! -e docs/guides/setup
	@test ! -e docs/setup
	@echo "==> ADRs"
	@test -f docs/adr/0001-python-not-go.md
	@test -f docs/adr/0002-ruamel-yaml.md
	@test -f docs/adr/0003-multi-window-burn.md
	@echo "==> runbooks"
	@test -f docs/runbooks/README.md
	@test -f docs/runbooks/promotion-bot.md
	@test -f docs/runbooks/slo-kit.md
	@test -f docs/runbooks/platform-tenant.md
	@echo "==> examples + assets"
	@test -f examples/gitops/values-images.yaml
	@test -f examples/gitops/trivy-blocked.json
	@test -f examples/slo/boutique.yaml
	@test -f examples/tenant/payments.yaml
	@test -f assets/images/platform-ops-python-cli-infographic.png
	@test -f assets/images/README.md
	@echo "==> package + CI"
	@test -f src/platform_ops/promotion/cli.py
	@test -f src/platform_ops/slo/cli.py
	@test -f src/platform_ops/tenant/cli.py
	@test -f .github/workflows/ci.yml
	@test -f .env.example
	@test ! -e Dockerfile
	@test ! -e .dockerignore
	@test ! -e CHANGELOG.md
	@test ! -e CONTRIBUTING.md
	@test ! -e .pre-commit-config.yaml
	@test ! -e .python-version
	@echo "==> content anchors"
	@grep -q 'Dry-run' README.md
	@grep -q 'do \*\*not\*\* deploy' README.md
	@grep -q 'promotion-bot' README.md
	@grep -q 'slo-kit' README.md
	@grep -q 'platform-tenant' README.md
	@grep -q 'docs/architecture.md' README.md
	@grep -q 'make validate' README.md
	@echo "==> ban-word sweep (markdown only; pattern lives in this recipe)"
	@if command -v rg >/dev/null 2>&1; then \
		! rg -n -i '\b(portfolio|hiring|hire|interview|recruiter|candidate|resume|showcase)\b' \
			--glob '*.md' .; \
	else \
		! find . -name '*.md' -not -path './.venv/*' -not -path './.git/*' \
			-exec grep -nIE '\b(portfolio|hiring|hire|interview|recruiter|candidate|resume|showcase)\b' {} +; \
	fi
	@echo "docs-check: OK"

clean:
	rm -rf $(VENV) .pytest_cache .mypy_cache .ruff_cache .coverage htmlcov dist build *.egg-info src/*.egg-info
