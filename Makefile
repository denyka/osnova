# osnova — automation entrypoint. `make` or `make help` lists targets.

# hq:begin _setup_makefile/makefile_quality.fragment
.DEFAULT_GOAL := help

# No built-in rules: an unknown target fails instead of make's `.sh` rule
# copying `<target>.sh` to an executable `./<target>`.
MAKEFLAGS += --no-builtin-rules
.SUFFIXES:

# A type's block adds its recipes to TEST_TARGETS and FORMAT_TARGETS, a
# repository a refusal to CLEAN_TARGETS; they are read after every block is,
# hence the second expansion.
.SECONDEXPANSION:
PRE_COMMIT_BIN ?= pre-commit
.PHONY: help install_hooks lint format test clean

help: ## Show this help
	@awk 'BEGIN {FS = ":.*## "; printf "\nosnova — make targets\n"} \
		/^##@/ {printf "\n\033[1m%s\033[0m\n", substr($$0, 5); next} \
		/^[a-zA-Z0-9_-]+:.*## / {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}' \
		$(MAKEFILE_LIST)
	@echo ""

##@ Quality

install_hooks: ## Install the git hooks (the hook types the pre-commit config names)
	@$(PRE_COMMIT_BIN) install

lint: ## Run every linter (pre-commit on all files; the suites run in make test)
	@$(PRE_COMMIT_BIN) run --all-files

format: $$(FORMAT_TARGETS) ## Auto-fix whitespace, end-of-file and the types' formatting
	-@$(PRE_COMMIT_BIN) run trailing-whitespace --all-files
	-@$(PRE_COMMIT_BIN) run end-of-file-fixer --all-files

test: $$(TEST_TARGETS) ## Run the tests of every type the repository declares

clean: $$(CLEAN_TARGETS) ## Remove throwaway scratch and editor leftovers
	@rm -rf .tmp/ ./*.bak ./*.orig
	@echo "Cleaned: .tmp/ *.bak *.orig"
# hq:end

# hq:begin _std_shell/makefile_shell.fragment
TEST_TARGETS += test_shell
.PHONY: test_shell

test_shell:
	@bash tests/run.sh
# hq:end

.PHONY: build smoke scan digests

##@ Images

IMAGE ?= ghcr.io/denyka/osnova/debian13:latest

build: ## Resolve the bases, then bake every target for this host's architecture, loaded locally
	@bases="$$(bash tools/resolve_bases.sh)" || exit 1; \
	epoch="$$(date -u +%s)"; \
	created="$$(date -u -d "@$${epoch}" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -r "$${epoch}" +%Y-%m-%dT%H:%M:%SZ)"; \
	env $${bases} \
		REVISION="$$(git rev-parse HEAD)" CREATED="$${created}" SOURCE_DATE_EPOCH="$${epoch}" \
		docker buildx bake --load

smoke: ## Boot IMAGE=<ref> under both run contracts and assert the systemd contract
	@OSNOVA_SMOKE_IMAGE="$(IMAGE)" bash tests/smoke/smoke.sh

scan: ## Trivy IMAGE=<ref> with the pipeline's settings: fixable HIGH and CRITICAL fail
	@trivy image --image-src docker --scanners vuln --ignore-unfixed --severity HIGH,CRITICAL --exit-code 1 "$(IMAGE)"

digests: ## Print the live base digests the next build would use
	@bash tools/resolve_bases.sh
