SHELL := /bin/bash
.SHELLFLAGS := -e -o pipefail -c

# Runs the playbook on a fresh Ubuntu VM with lima (`brew install lima`,
# also in the Brewfile).
VM_NAME ?= dev-provisioning
# The Ubuntu release that CI's ubuntu-latest runs.
VM_TEMPLATE ?= ubuntu-26.04
# Empty for the host's architecture: Homebrew supports ARM64 Linux, so
# the VM runs natively on Apple Silicon. Set x86_64 to match CI.
VM_ARCH ?=

REPO_ROOT := $(abspath $(CURDIR)/..)
# The VM mounts only this repository, read-only. The playbook runs on a
# copy, so that .venv and collections are built inside the VM and never
# written to the host.
VM_REPO := ~/dev-provisioning

.DEFAULT_GOAL := all

.PHONY: all
all: setup test

# Create the VM if it does not exist, and start it.
.PHONY: setup
setup:
	@if ! limactl list --quiet | grep -qx '$(VM_NAME)'; then \
		limactl create --tty=false --name=$(VM_NAME) --mount-only=$(REPO_ROOT) \
			$(if $(VM_ARCH),--arch=$(VM_ARCH)) template://$(VM_TEMPLATE); \
	fi
	limactl start --tty=false $(VM_NAME)
	limactl shell --workdir=/ $(VM_NAME) bash -c 'sudo apt-get update -qq && sudo apt-get install -y -qq make rsync'

# Copy the working tree, uncommitted changes included, into the VM.
.PHONY: sync
sync:
	limactl shell --workdir=/ $(VM_NAME) bash -c 'rsync -a --delete \
		--exclude=.venv/ --exclude=collections/ --exclude=.ansible/ --exclude="*.log" \
		$(REPO_ROOT)/ $(VM_REPO)/'

# Bootstrap and provision as on a new machine, then check that a second
# run changes nothing.
.PHONY: test
test: sync
	limactl shell --workdir=/ $(VM_NAME) bash -c 'cd $(VM_REPO) && make bootstrap deps provision idempotence'

.PHONY: ssh
ssh:
	limactl shell --workdir=/ $(VM_NAME)

.PHONY: clean
clean:
	limactl delete --force $(VM_NAME) || true
