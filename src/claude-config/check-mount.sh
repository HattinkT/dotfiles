#!/bin/sh
# Warn when CLAUDE_CONFIG_DIR is not the shared WSL folder. When the volume
# claude-code-config does not exist yet, Docker silently creates an empty
# regular volume with that name, and Claude Code would start from scratch in
# it. Docker keeps regular volumes under /var/lib/docker/volumes, which shows
# up as the mount root in /proc/self/mountinfo.
dir="${CLAUDE_CONFIG_DIR:-/home/hattinkt/.claude}"

root="$(awk -v dir="$dir" '$5 == dir { print $4 }' /proc/self/mountinfo | tail -n 1)"

case "$root" in
  "")
    problem="$dir is not mounted"
    ;;
  /var/lib/docker/volumes/*)
    problem="$dir is a plain Docker volume ($root), not the WSL folder"
    ;;
  *)
    exit 0
    ;;
esac

cat >&2 <<EOF
WARNING (claude-config feature): $problem.
Claude Code will not share its config with WSL. Fix on WSL, then rebuild:

  docker volume rm claude-code-config   # only if it exists as a plain volume
  docker volume create --driver local \\
    --opt type=none --opt o=bind --opt device=\$HOME/.claude claude-code-config
EOF
