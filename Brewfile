# Homebrew packages installed by the homebrew role.
# Compare with this machine: make brew-check

# Not a Homebrew setting: the Makefile sets it from DEV_PROFILE.
# When it is unset, only the common packages are installed.
profile = ENV.fetch("HOMEBREW_DEV_PROFILE", nil)

# Common to macOS and Linux
brew "aqua"
brew "bat"
brew "direnv"
brew "duf"
brew "eza"
brew "fd"
brew "fish"
brew "gh"
brew "ghq"
brew "mise"
brew "neovim"
brew "peco"
brew "ripgrep"
brew "tmux"
brew "uv"

uv "powerline-status", with: ["psutil"]
uv "skill-seekers"

if OS.mac?
  brew "age"
  brew "awscli"
  brew "coreutils"
  brew "curl"
  brew "d2"
  brew "fzf"
  brew "git-delta"
  brew "gnu-sed"
  brew "gnu-tar"
  brew "gnupg"
  brew "go-task"
  brew "jq"
  brew "lima"
  brew "nmap"
  brew "procs"
  brew "starship"
  brew "tree"
  brew "watch"
  brew "yq"

  cask "1password"
  cask "1password-cli"
  cask "alfred"
  cask "codex"
  cask "elgato-stream-deck"
  cask "ghostty"
  cask "gitify"
  cask "jetbrains-toolbox"
  cask "karabiner-elements"
  cask "obsidian"
  cask "slack"
  cask "visual-studio-code"
  cask "wireshark-app"
  cask "zed"
end

# Private machines only
if OS.mac? && profile == "private"
  brew "exiftool"
  brew "ffmpeg"
  brew "tailscale"

  cask "discord"
  cask "docker-desktop"
  cask "google-chrome"
  cask "notion"
  cask "ollama-app"
  cask "tailscale-app"
end

# Work machines only
if OS.mac? && profile == "work"
end
