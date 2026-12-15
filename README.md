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
