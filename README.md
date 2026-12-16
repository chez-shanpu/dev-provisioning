# dev-provisioning

Ansible playbook that installs tools and applies OS settings on my development machines (macOS and Debian/Ubuntu).

Configuration files are not managed here.
They live in [chez-shanpu/dotfiles](https://github.com/chez-shanpu/dotfiles) and are set up separately with chezmoi.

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

Run only some roles with tags:

```sh
$ make provision PLAYBOOK_OPTS="--ask-become-pass --tags fish,tmux"
```

## CI

`.github/workflows/ansible.yaml` runs on pull requests, on pushes to main, and weekly:

- `lint` checks that `.github/workflows/actions.lock` and `aqua-checksums.json` are up to date, then runs `make deps lint`.
- `provision` runs `make bootstrap deps provision idempotence` on Ubuntu and macOS.

The actions the workflows use are pinned to commits in `.github/workflows/actions.lock`.
After changing a `uses:` line, regenerate it with [`gh actions-lock`](https://github.com/github/gh-actions-lock) (`gh extension install github/gh-actions-lock`).

## Dependency updates

Dependabot updates the GitHub Actions weekly, and regenerates the matching entries in `actions.lock` in the same pull request (`.github/dependabot.yml`).

## Secret scanning

`git push` runs [betterleaks](https://github.com/betterleaks/betterleaks) on the commits being pushed via `.githooks/pre-push`, and blocks the push if it finds a secret.

- `make hooks` sets `core.hooksPath` to `.githooks`. `make` (`make all`) runs it too.
- betterleaks is installed by aqua (`make deps`, or `aqua i -l` at the repository root).
- Add the fingerprint of a false positive to `.betterleaksignore`, or skip the check with `git push --no-verify`.
