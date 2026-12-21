.PHONY: fetch-spec regenerate-client clean-client regenerate-models test test-verbose test-coverage test-watch requirements lint format check help

help:
	@echo "Available targets:"
	@echo ""
	@echo "Models Only (datamodel-code-generator):"
	@echo "  fetch-spec              - Download Cinder's v1 and v2 specs into static/ (CINDER_SPEC_HOST, default rover.cinderapp.com)"
	@echo "  regenerate-models       - Generate Pydantic models from the specs in static/"
	@echo "                            → Creates: src/cinder/generated/models.py (from static/openapi_v1.json + static/openapi_v2.json, merged)"
	@echo "                            →          src/cinder/generated/custom_models.py (from static/custom.json)"
	@echo ""
	@echo "Code Quality:"
	@echo "  lint                    - Run ruff linter"
	@echo "  format                  - Format code with ruff"
	@echo "  check                   - Run linter and check formatting (CI-friendly)"
	@echo ""
	@echo "Testing:"
	@echo "  test                    - Run all tests"
	@echo "  test-verbose            - Run tests with verbose output"
	@echo "  test-coverage           - Run tests with coverage report"
	@echo "  test-watch              - Run tests in watch mode (re-run on file changes)"
	@echo ""
	@echo "Dependencies:"
	@echo "  requirements            - Generate requirements.txt from uv.lock"
	@echo ""
	@echo "Cleanup:"
	@echo "  clean-models            - Remove all generated code"
	@echo ""

CINDER_SPEC_HOST ?= rover.cinderapp.com
MERGED_SPEC := build/openapi.json

fetch-spec:
	@echo "Fetching Cinder's OpenAPI specs from $(CINDER_SPEC_HOST)..."
	curl -fsS https://$(CINDER_SPEC_HOST)/api/v1/openapi.json | python3 -m json.tool --indent 2 --no-ensure-ascii > static/openapi_v1.json
	curl -fsS https://$(CINDER_SPEC_HOST)/api/v2/openapi.json | python3 -m json.tool --indent 2 --no-ensure-ascii > static/openapi_v2.json
	@echo "✓ Saved static/openapi_v1.json and static/openapi_v2.json"

regenerate-models:
	@echo "Regenerating Pydantic models from static/openapi_v1.json, static/openapi_v2.json and static/custom.json..."
	@echo "→ Using datamodel-code-generator"
	uv run python scripts/merge_specs.py static/openapi_v1.json static/openapi_v2.json static/spec_overrides.json $(MERGED_SPEC)
	rm -rf src/cinder/generated
	mkdir -p src/cinder/generated
	uv run datamodel-codegen \
		--input $(MERGED_SPEC) \
		--output src/cinder/generated/models.py \
		--output-model-type pydantic_v2.BaseModel \
		--input-file-type openapi
	cat static/model_aliases.py >> src/cinder/generated/models.py
	uv run datamodel-codegen \
		--input static/custom.json \
		--output src/cinder/generated/custom_models.py \
		--output-model-type pydantic_v2.BaseModel \
		--input-file-type openapi
	@echo "✓ Models regenerated successfully!"
	@echo "  Generated: src/cinder/generated/models.py"
	@echo "  Generated: src/cinder/generated/custom_models.py"

clean-models:
	@echo "Removing generated code..."
	rm -rf src/cinder/generated
	@echo "✓ Generated code removed!"

lint:
	@echo "Running ruff linter..."
	uv run ruff check src tests
	@echo "✓ Linting completed!"

format:
	@echo "Formatting code with ruff..."
	uv run ruff format src tests
	@echo "✓ Code formatted!"

check:
	@echo "Running code quality checks..."
	uv run ruff check src tests
	uv run ruff format --check src tests
	@echo "✓ All checks passed!"

test:
	@echo "Running tests..."
	uv run pytest
	@echo "✓ Tests completed!"

test-verbose:
	@echo "Running tests with verbose output..."
	uv run pytest -v

test-coverage:
	@echo "Running tests with coverage report..."
	uv run pytest --cov=cinder --cov-report=term-missing --cov-report=html
	@echo ""
	@echo "✓ Coverage report generated!"
	@echo "  View HTML report: open htmlcov/index.html"

test-watch:
	@echo "Running tests in watch mode..."
	@echo "Press Ctrl+C to stop"
	uv run pytest-watch

requirements:
	@echo "Generating requirements.txt from uv.lock..."
	uv export --format requirements-txt --no-dev > requirements.txt
	@echo "✓ requirements.txt generated!"
	@echo ""
	@echo "To include dev dependencies, run:"
	@echo "  uv export --format requirements-txt > requirements-dev.txt"
