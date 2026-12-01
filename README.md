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

## Claude Code

`install.sh` installs the `claude` CLI with the native installer into
`~/.local/bin`, where it keeps itself up to date. It is installed again after
every rebuild; the config is not, see below.

### Shared config (feature `claude-config`)

WSL and every dev container use one Claude Code config folder, WSL
`/home/hattinkt/.claude`: same login, user `CLAUDE.md` and `settings.json`,
memory, plans and sessions everywhere, nothing lost on a rebuild, and a
session started in one environment can be resumed in another with
`claude --resume <id>`. That folder holds credentials and project details,
so none of it is kept in this public repo.

The dev container feature in `src/claude-config` mounts the Docker volume
`claude-code-config` at `/home/hattinkt/.claude` (the same path as on WSL) and
sets `CLAUDE_CONFIG_DIR` to it. The path is fixed because a feature's
`containerEnv` cannot use variables such as `${localEnv:HOME}`, so the
feature only fits a WSL user `hattinkt`; `install.sh` has no such limit.

The `ide` subfolder is the exception: the feature mounts a volume per
container (`claude-code-ide-<devcontainerId>`) over it. Claude Code removes
IDE lock files whose process it cannot see, and the lock files do not record
which environment they belong to, so with a shared `ide` folder a `claude` in
one environment deletes the locks of the VS Code in the other, which breaks
`/ide` there.

The feature is published to `ghcr.io/hattinkt/dotfiles/claude-config` by the
workflow in `.github/workflows` on every push to `src/`. Add it to every
container through VS Code user `settings.json`, without touching project
files:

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

## clangd

`install.sh` installs `clangd/config.yaml` as the clangd user config
(`~/.config/clangd/config.yaml`). It switches off diagnostics, clang-tidy and
the include cleanup hints in headers under `/usr`, such as the C++ standard
library. Since clangd 17 the include cleanup hints are on by default and show
up in every header opened in the editor, whatever the project. A project
`.clangd` only applies to files inside the project, so it cannot cover these.
Restart the clangd language server after a change.
