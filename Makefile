SHELL := /bin/bash
.SHELLFLAGS := -e -o pipefail -c

UNAME := $(shell uname)

# On a fresh machine this Makefile installs Homebrew and aqua itself,
# so their bin directories may not be on PATH yet.
AQUA_ROOT_DIR ?= $(or $(XDG_DATA_HOME),$(HOME)/.local/share)/aquaproj-aqua
export PATH := $(AQUA_ROOT_DIR)/bin:$(PATH):/opt/homebrew/bin:/home/linuxbrew/.linuxbrew/bin

# private or work, to choose the profile's packages in the Brewfile.
# Renamed because brew passes few variables other than HOMEBREW_* through.
export HOMEBREW_DEV_PROFILE := $(DEV_PROFILE)

AQUA_BIN := $(AQUA_ROOT_DIR)/bin
BREW ?= env brew
AQUA ?= env aqua
UV ?= $(AQUA_BIN)/uv
ACTIONLINT ?= $(AQUA_BIN)/actionlint
ANSIBLE_PLAYBOOK ?= $(UV) run --no-sync ansible-playbook
ANSIBLE_GALAXY ?= $(UV) run --no-sync ansible-galaxy
ANSIBLE_LINT ?= $(UV) run --no-sync ansible-lint

PLAYBOOK := ./dev-provisioning.yaml
PLAYBOOK_VARS := -e "ansible_user=$(shell whoami)"
PLAYBOOK_OPTS ?=
IDEMPOTENCE_LOG ?= idempotence.log

.DEFAULT_GOAL := all

.PHONY: all
all: bootstrap deps hooks lint provision

.PHONY: brew-Linux
brew-Linux:
	@if ! command -v brew &> /dev/null; then \
		echo "Installing Homebrew for Linux..."; \
		/bin/bash -c "$$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; \
		echo >> ~/.bashrc; \
		echo 'eval "$$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"' >> ~/.bashrc; \
		sudo apt-get install -y build-essential; \
	else \
		echo "Homebrew is already installed"; \
	fi

.PHONY: brew-Darwin
brew-Darwin:
	@if ! command -v brew &> /dev/null; then \
		echo "Installing Homebrew for macOS..."; \
		/bin/bash -c "$$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; \
		echo 'eval "$$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile; \
	else \
		echo "Homebrew is already installed"; \
	fi

.PHONY: brew
brew: brew-$(UNAME)

# Install what is needed before the playbook can run: Homebrew and aqua.
.PHONY: bootstrap
bootstrap: brew
	$(BREW) install aqua

# Install the pinned tools: uv, betterleaks and actionlint with aqua,
# ansible-core and ansible-lint with uv, and the Ansible collections.
# uv sync --locked fails where uv is configured with an index other than the
# one in uv.lock. Export the locked versions and hashes instead, and install
# them from the index of this machine.
.PHONY: deps
deps:
	$(AQUA) i -l
	$(UV) venv --allow-existing
	$(UV) export --quiet --frozen --no-emit-project --format requirements.txt | $(UV) pip sync --require-hashes -
	$(ANSIBLE_GALAXY) collection install -r requirements.yml

.PHONY: lint
lint:
	$(ANSIBLE_PLAYBOOK) $(PLAYBOOK_VARS) --syntax-check $(PLAYBOOK)
	$(ANSIBLE_LINT)
	$(ACTIONLINT)

.PHONY: provision
provision:
	$(ANSIBLE_PLAYBOOK) $(PLAYBOOK_VARS) $(PLAYBOOK_OPTS) $(PLAYBOOK)

# Run the playbook again and fail if it changed anything.
.PHONY: idempotence
idempotence:
	$(ANSIBLE_PLAYBOOK) $(PLAYBOOK_VARS) $(PLAYBOOK_OPTS) $(PLAYBOOK) | tee $(IDEMPOTENCE_LOG)
	@if grep -Eq 'changed=0[[:space:]]+unreachable=0[[:space:]]+failed=0' $(IDEMPOTENCE_LOG); then \
		echo 'Idempotence test: pass'; \
	else \
		echo 'Idempotence test: fail'; \
		exit 1; \
	fi

.PHONY: hooks
hooks:
	git config core.hooksPath .githooks

# Compare the Brewfile with this machine: what is missing, then what is
# installed but not in the Brewfile. Nothing is installed or removed.
# Homebrew's bin comes first so that brew bundle runs Homebrew's uv, not
# aqua's shim (see roles/homebrew).
.PHONY: brew-check
brew-check:
	PATH="$$($(BREW) --prefix)/bin:$$PATH" $(BREW) bundle check --no-upgrade --verbose --file=Brewfile || true
	PATH="$$($(BREW) --prefix)/bin:$$PATH" $(BREW) bundle cleanup --file=Brewfile
