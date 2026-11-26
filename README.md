# dotfiles

Personal setup applied automatically to VS Code Dev Containers.

Configure in VS Code user `settings.json`:

```json
{
  "dotfiles.repository": "<path-or-git-url-to-this-repo>",
  "dotfiles.targetPath": "~/dotfiles",
  "dotfiles.installCommand": "install.sh"
}
```

`install.sh` runs once per container, after it's created. It is safe to re-run
by hand.

## Shared Claude Code config (feature `claude-config`)

WSL and every dev container use one Claude Code config folder, WSL
`/home/hattinkt/.claude`: same login, settings, memory and sessions
everywhere, nothing lost on a rebuild, and a session started in one
environment can be resumed in another with `claude --resume <id>`.

The dev container feature in `src/claude-config` mounts the Docker volume
`claude-code-config` at `/home/hattinkt/.claude` (the same path as on WSL) and
sets `CLAUDE_CONFIG_DIR` to it. The path is fixed because a feature's
`containerEnv` cannot use variables such as `${localEnv:HOME}`, so the
feature only fits a WSL user `hattinkt`; `install.sh` has no such limit. It is published to
`ghcr.io/hattinkt/dotfiles/claude-config` by the workflow in
`.github/workflows` on every push to `src/`. Add it to every container through
VS Code user `settings.json`, without touching project files:

```json
{
  "dev.containers.defaultFeatures": {
    "ghcr.io/hattinkt/dotfiles/claude-config:1": {}
  }
}
```

One-time setup on WSL, with no Claude Code session running:

```sh
# Keep .claude.json inside the folder (CLAUDE_CONFIG_DIR moves it there).
echo 'export CLAUDE_CONFIG_DIR="$HOME/.claude"' >> ~/.profile
mv ~/.claude.json ~/.claude/.claude.json

# A volume that is the WSL folder itself, not separate storage.
docker volume create --driver local \
  --opt type=none --opt o=bind --opt device="$HOME/.claude" claude-code-config
```

Restart VS Code afterwards so its WSL server picks up `CLAUDE_CONFIG_DIR`.
Create the volume before any container that uses the feature starts:
otherwise Docker creates an empty plain volume with that name, and the
feature prints a warning with the fix at container start.

Containers started with the devcontainer CLI do not read VS Code settings;
add the feature with
`devcontainer up --additional-features '{"ghcr.io/hattinkt/dotfiles/claude-config:1": {}}'`.

## GitHub CLI

`install.sh` installs the latest `gh` release binary into `~/.local/bin`, as
the container user and without root. GitHub provides no user-level install
script for `gh`, and its apt repo needs root. The login is stored in the
container, so run `gh auth login` again after a rebuild, or set `GH_TOKEN`.

## Claude Code

`install.sh` installs the `claude` CLI and symlinks:

| In the container          | Points to                   |
|---------------------------|-----------------------------|
| `~/.claude/CLAUDE.md`     | `claude/CLAUDE.md`          |
| `~/.claude/settings.json` | `claude/settings.json`      |

Edits made through those links land in `~/dotfiles`; commit and push them from
there, or they are lost when the container is rebuilt.

### Per-project memory and plans

Project memory and plans can contain project details, so they are not kept in
this repo. They live in a `.claude-local` folder in the project itself, which is
on the workspace mount and survives container rebuilds:

```
/workspaces/<project>/.claude-local/
  memory/   -> linked as ~/.claude/projects/<project-key>/memory
  plans/    -> linked as ~/.claude/plans
```

One-time setup per project clone:

```sh
cd /workspaces/<project>
mkdir -p .claude-local/memory .claude-local/plans
echo '.claude-local/' >> .git/info/exclude   # local to this clone, never committed

# If Claude was already used in this container, copy its current memory and
# plans in first (the project key is the path with non-alphanumerics as '-').
key="$(pwd | sed 's/[^A-Za-z0-9]/-/g')"
cp -a ~/.claude/projects/"$key"/memory/. .claude-local/memory/ 2>/dev/null || true
cp -a ~/.claude/plans/. .claude-local/plans/ 2>/dev/null || true

~/dotfiles/install.sh                        # create the links
```

Existing files or folders at a link target are moved aside to
`<name>.bak.<timestamp>` rather than overwritten. Once the links work (check
with `ls -ld ~/.claude/plans ~/.claude/projects/*/memory`), remove the
backups:

```sh
rm -rf ~/.claude/*.bak.* ~/.claude/projects/*/*.bak.*
```

`~/.claude/plans` is shared by all projects, so if a container has several
projects with `.claude-local/plans`, only the first one is linked.

Never commit `~/.claude/.credentials.json`, `history.jsonl`, session transcripts
(`projects/*/*.jsonl`), `file-history/` or `paste-cache/`.
