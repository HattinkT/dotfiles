#!/usr/bin/env bash
# Run automatically by VS Code Dev Containers after the dotfiles repo is cloned
# into a devcontainer (see "dotfiles.installCommand" in VS Code user settings).
# Safe to re-run by hand.
set -euo pipefail

# The native installer puts claude in ~/.local/bin and keeps it up to date.
# The Claude Code config itself comes from the claude-config feature.
if ! command -v claude &> /dev/null; then
  curl -fsSL https://claude.ai/install.sh | bash
fi

# gh has no user-level install script and its apt repo needs root, so install
# the latest release binary into ~/.local/bin instead.
install_gh() {
  local arch version name tmp
  case "$(uname -m)" in
    x86_64) arch=amd64 ;;
    aarch64|arm64) arch=arm64 ;;
    *) echo "install.sh: no gh build for $(uname -m), skipping" >&2; return 0 ;;
  esac
  # The "latest" release URL redirects to .../releases/tag/v<version>.
  version="$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/cli/cli/releases/latest)"
  version="${version##*/v}"
  name="gh_${version}_linux_${arch}"
  tmp="$(mktemp -d)"
  curl -fsSL "https://github.com/cli/cli/releases/download/v${version}/${name}.tar.gz" | tar -xz -C "$tmp"
  mkdir -p "$HOME/.local/bin"
  install -m 755 "$tmp/$name/bin/gh" "$HOME/.local/bin/gh"
  rm -rf "$tmp"
}

if ! command -v gh &> /dev/null && [ ! -x "$HOME/.local/bin/gh" ]; then
  install_gh
fi

# clangd user config: applies to every project, unlike a project .clangd.
mkdir -p "$HOME/.config/clangd"
install -m 644 "$(dirname "$0")/clangd/config.yaml" "$HOME/.config/clangd/config.yaml"

if ! grep -q '.local/bin' ~/.bashrc 2>/dev/null; then
  echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
fi
