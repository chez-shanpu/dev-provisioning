# dev-provisioning

Ansible playbook that installs tools and applies OS settings on my development machines (macOS and Debian/Ubuntu).

Configuration files are not managed here.
They live in [chez-shanpu/dotfiles](https://github.com/chez-shanpu/dotfiles) and are set up separately with chezmoi.
The one exception is the list of language runtimes and tools for mise (see [Runtimes](#runtimes)), so that the playbook alone installs them.

## Usage

```sh
$ make PLAYBOOK_OPTS="--ask-become-pass"
```

`make` (`make all`) runs these targets in order:

| Target | What it does |
|---|---|
| `bootstrap` | Installs Homebrew if missing, then aqua. |
| `deps` | Installs the pinned tools: uv, betterleaks, shellcheck and actionlint with aqua (`aqua.yaml`), ansible-core and ansible-lint with uv (`pyproject.toml`, `uv.lock`), and the Ansible collections (`requirements.yml`) into `./collections`. |
| `hooks` | Sets `core.hooksPath` to `.githooks`. |
| `lint` | Runs the syntax check, ansible-lint on the whole repository, and actionlint. |
| `provision` | Runs the playbook. |

`make idempotence` runs the playbook again and fails if anything changed.
CI runs it after `provision`.

Run only some roles with tags.
Packages are installed by the `homebrew` role, so add its tag when the other roles need them:

```sh
$ make provision PLAYBOOK_OPTS="--ask-become-pass --tags homebrew,fish"
```

## Homebrew packages

`Brewfile` lists the formulae, casks and uv tools, with the macOS-only ones under `if OS.mac?`.
The `homebrew` role installs whatever `brew bundle check` reports missing; it does not upgrade or remove anything.

- `make brew-check` compares the Brewfile with this machine: what is missing, and what is installed but not listed. It changes nothing.
- Add a package with `brew bundle add --file=Brewfile <name>` (`--cask`, `--uv` for the other kinds), or by editing the Brewfile.

## Runtimes

[mise](https://mise.jdx.dev/) installs Go, Node.js, pnpm, Python, kubectl, kustomize, kubectx and krew at the versions in `roles/mise/files/dev-provisioning.toml`.

- The `mise` role copies that file to `~/.config/mise/conf.d/dev-provisioning.toml` and runs `mise install` when something is missing. `~/.config/mise/config.toml` overrides it and is left to `mise use -g` and the dotfiles.
- Activating mise in the shell (`mise activate fish`) belongs to the dotfiles.

## CI

`.github/workflows/ansible.yaml` runs on pull requests, on pushes to main, and weekly:

- `lint` checks that `.github/workflows/actions.lock` and `aqua-checksums.json` are up to date, then runs `make deps lint`.
- `provision` runs `make bootstrap deps provision idempotence` on Ubuntu and macOS.

## Testing on a VM

`test/Makefile` runs the playbook on a fresh Ubuntu VM with [lima](https://lima-vm.io/), as on a new machine:

```sh
$ make -C test         # create and start the VM, then run the test
$ make -C test test    # run the test again on the same VM
$ make -C test clean   # delete the VM
```

- The VM runs the Ubuntu release of CI's `ubuntu-latest` (`VM_TEMPLATE`), on the host's architecture. CI covers x86_64 only; set `VM_ARCH=x86_64` to match it.
- It mounts only this repository, read-only. `make -C test test` copies the working tree, uncommitted changes included, into the VM and runs `make bootstrap deps provision idempotence` there.

## Pinned actions

The actions the workflows use are pinned to commits in `.github/workflows/actions.lock`.
After changing a `uses:` line, regenerate it with [`gh actions-lock`](https://github.com/github/gh-actions-lock) (`gh extension install github/gh-actions-lock`).

## Dependency updates

Dependabot updates the GitHub Actions weekly, and regenerates the matching entries in `actions.lock` in the same pull request (`.github/dependabot.yml`).

[Renovate](https://docs.renovatebot.com/) updates everything else weekly (`renovate.json5`). It runs in this repository's `renovate` workflow, not as the hosted app:

- aqua packages (`aqua.yaml` and `aqua-checksums.json`). After editing `aqua.yaml` by hand, run `aqua update-checksum -prune`.
- ansible-core, ansible-lint and Python (`pyproject.toml`, `uv.lock`, `.python-version`).
- Ansible collections (`requirements.yml`).
- The runtimes for mise (`roles/mise/files/dev-provisioning.toml`).
- Its own image (`.github/workflows/renovate.yaml`).

Neither of them merges automatically, and both wait 7 days after a release before proposing it.

The `renovate` workflow runs every day. It opens pull requests on Monday mornings, and only updates the open ones on the other days. A manual run opens them right away:

```sh
$ gh workflow run renovate.yaml
```

GitHub disables scheduled workflows after 60 days without activity in the repository. `gh workflow enable renovate.yaml` turns it on again.

### GitHub App for Renovate

The workflow uses the token of a GitHub App, since CI does not run by itself on pull requests opened with `GITHUB_TOKEN`. To set it up:

1. [Create a GitHub App](https://github.com/settings/apps/new) with the webhook off and these repository permissions:
   - Read and write: Checks, Commit statuses, Contents, Issues, Pull requests, Workflows
   - Read-only: Administration, Dependabot alerts, Metadata
2. Install it on this repository only.
3. Generate a private key, and register it and the client ID:

   ```sh
   $ gh variable set RENOVATE_APP_CLIENT_ID --body <client ID>
   $ gh secret set RENOVATE_APP_PRIVATE_KEY < <private key>.pem
   ```

## Secret scanning

`git push` runs [betterleaks](https://github.com/betterleaks/betterleaks) on the commits being pushed via `.githooks/pre-push`, and blocks the push if it finds a secret.

- `make hooks` sets `core.hooksPath` to `.githooks`. `make` (`make all`) runs it too.
- betterleaks is installed by aqua (`make deps`, or `aqua i -l` at the repository root).
- Add the fingerprint of a false positive to `.betterleaksignore`, or skip the check with `git push --no-verify`.
