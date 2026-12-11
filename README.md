# devclean

One command to free disk space on a development machine.

## What it does

| Step | Command |
| --- | --- |
| `composer` | `composer clear-cache` |
| `npm` | `npm cache clean --force` |
| `pnpm` | `pnpm store prune` |
| `yarn` | `yarn cache clean` |
| `brew` | `brew cleanup --prune=all` |
| `docker` | `docker builder prune -a`, `docker container prune`, `docker image prune -a` |
| `landed` | `git landed-all -d <dir>` for every configured folder |

A step is skipped when its tool is not installed, so the same script works on machines with different setups. The `docker` step is also skipped when the daemon is not running.

The `landed` step deletes local branches (and their worktrees) already landed on the default branch, in every repository under the configured folders. It asks once per repository. Dirty worktrees and branches not verified as landed are never touched.

Only list folders whose repositories you trust. `git landed-all` runs git inside every repository it finds. It disables their hooks and fsmonitor command, but other settings in a repository's `.git/config` (remote helpers, filters) can still run commands.

## Bundled git commands

The repository ships the two commands used by the `landed` step. They also work on their own.

```sh
git landed            # current repository: list, then ask before deleting
git landed -n         # list only
git landed -y         # delete without asking
git landed-all [dir]  # every repository under dir: list only
git landed-all -d     # delete, asking once per repository
git landed-all -y     # delete without asking
```

Warning: `docker image prune -a` removes every image not used by a container, and it runs after stopped containers are removed. Images of stopped projects will be downloaded or built again on the next start.

## Install

```sh
curl -fsSL https://raw.githubusercontent.com/danielebarbaro/devclean/main/install.sh | bash
```

No root needed. The installer downloads `devclean`, `git-landed` and `git-landed-all` to `~/.local/bin`, writes `~/.config/devclean/config` from `config.example`, and finishes with a dry run that deletes nothing.

Re-running the installer is safe. It updates the commands and keeps the existing config.

`~/.local/bin` must be on the `PATH`. Set `DEVCLEAN_BIN_DIR` to install somewhere else.

## Usage

```sh
devclean      # run everything, Docker and git landed ask before deleting
devclean -n   # dry run, print the commands only
devclean -y   # no confirmations
```

The exit code is 1 when at least one command failed.

## Config

`~/.config/devclean/config` (or `$XDG_CONFIG_HOME/devclean/config`) is a bash file with two settings.

- `SKIP`: steps to skip, space separated. Example: `SKIP="docker landed"`.
- `LANDED_DIRS`: folders whose repositories are cleaned by `git landed-all`. Empty means none.

Without a config file every step runs and no folder is scanned.

## Project layout

```
bin/devclean        the cleanup command
bin/git-landed      delete landed branches in one repository
bin/git-landed-all  run git landed on every repository under a folder
config.example      config template
install.sh          installer
test/               bats tests
```

## Development

Requires `shellcheck` and `bats`.

```sh
make check   # lint and tests
```

To run the commands straight from a clone, symlink them instead of using the installer.

```sh
ln -sf "$PWD"/bin/* ~/.local/bin/
```

## License

MIT. See `LICENSE`.
