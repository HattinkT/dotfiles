#!/bin/sh
# Runs as root while the image is built. The mount and CLAUDE_CONFIG_DIR come
# from devcontainer-feature.json; this only installs the start-up check.
set -eu

mkdir -p /usr/local/share/claude-config
install -m 755 "$(dirname "$0")/check-mount.sh" /usr/local/share/claude-config/check-mount.sh
