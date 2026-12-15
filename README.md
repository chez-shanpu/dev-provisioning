# dev-provisioning

Ansible playbook that installs tools and applies OS settings on my development machines (macOS and Debian/Ubuntu).

Configuration files are not managed here.
They live in [chez-shanpu/dotfiles](https://github.com/chez-shanpu/dotfiles) and are set up separately with chezmoi.

## Usage

```sh
$ make PLAYBOOK_OPTS="--ask-become-pass"
```

Run only some roles with tags:

```sh
$ make provision PLAYBOOK_OPTS="--ask-become-pass --tags fish,tmux"
```

## Secret scanning

`git push` runs [betterleaks](https://github.com/betterleaks/betterleaks) on the commits being pushed via `.githooks/pre-push`, and blocks the push if it finds a secret.

- `make hooks` sets `core.hooksPath` to `.githooks`. `make` (`make all`) runs it too.
- betterleaks is installed by aqua (`aqua i -l` at the repository root). aqua itself is installed by the `tools` role.
- Add the fingerprint of a false positive to `.betterleaksignore`, or skip the check with `git push --no-verify`.
