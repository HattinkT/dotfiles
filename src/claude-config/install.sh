#!/bin/sh
# Runs as root while the image is built. The mounts and CLAUDE_CONFIG_DIR come
# from devcontainer-feature.json; this installs the start-up check and prepares
# the mount point of the per-container ide volume.
set -eu

mkdir -p /usr/local/share/claude-config
install -m 755 "$(dirname "$0")/check-mount.sh" /usr/local/share/claude-config/check-mount.sh

# Docker gives a new, empty volume the owner of the directory it is mounted on
# in the image. Without this the ide volume is owned by root and Claude Code
# cannot write its IDE lock files there.
mkdir -p /home/hattinkt/.claude/ide
chown "${_REMOTE_USER:-root}": /home/hattinkt/.claude/ide
