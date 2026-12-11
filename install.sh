#!/usr/bin/env bash
#
# devclean installer. No root needed:
#   curl -fsSL https://raw.githubusercontent.com/danielebarbaro/devclean/main/install.sh | bash
#
set -uo pipefail

REPO_RAW="${DEVCLEAN_REPO_RAW:-https://raw.githubusercontent.com/danielebarbaro/devclean/main}"
BIN_DIR="${DEVCLEAN_BIN_DIR:-$HOME/.local/bin}"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/devclean"
CONFIG="$CONFIG_DIR/config"

say() { printf '\n>> %s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# 1. Dependency check.
say "Checking dependencies"
command -v curl >/dev/null || die "curl not found."
command -v git  >/dev/null || die "git not found."

# 2. Install the commands.
say "Installing commands to $BIN_DIR"
mkdir -p "$BIN_DIR" || die "Cannot create $BIN_DIR"
for cmd in devclean git-landed git-landed-all; do
  # Download to a temp file and move it in place: a failed download never
  # leaves a broken command, and an existing symlink is replaced, not followed.
  tmp=$(mktemp "$BIN_DIR/.$cmd.XXXXXX") || die "Cannot write to $BIN_DIR"
  if ! curl -fsSL "$REPO_RAW/bin/$cmd" -o "$tmp"; then
    rm -f "$tmp"
    die "Failed to download $cmd"
  fi
  chmod 755 "$tmp"
  mv -f "$tmp" "$BIN_DIR/$cmd" || die "Cannot install $BIN_DIR/$cmd"
  echo "$BIN_DIR/$cmd"
done

# 3. Write the config, never overwriting an existing one.
if [ -f "$CONFIG" ]; then
  say "Keeping existing config at $CONFIG"
else
  say "Writing $CONFIG"
  mkdir -p "$CONFIG_DIR" || die "Cannot create $CONFIG_DIR"
  curl -fsSL "$REPO_RAW/config.example" -o "$CONFIG" || die "Failed to download config.example"
  echo "Edit it to choose the steps to skip and the folders to scan."
fi

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *) say "WARNING: $BIN_DIR is not on your PATH. Add it to your shell profile." ;;
esac

# 4. Verify with a dry run.
say "Verifying (dry run, nothing is deleted)"
"$BIN_DIR/devclean" -n || die "Dry run failed. Check $CONFIG."
say "Install complete. Run 'devclean' to clean up."
