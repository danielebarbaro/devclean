#!/usr/bin/env bats

# Installs from the working tree (file://) into temp folders, never into $HOME.

setup() {
  INSTALLER="$BATS_TEST_DIRNAME/../install.sh"
  export DEVCLEAN_REPO_RAW="file://$(cd "$BATS_TEST_DIRNAME/.." && pwd)"
  export DEVCLEAN_BIN_DIR="$BATS_TEST_TMPDIR/bin"
  export XDG_CONFIG_HOME="$BATS_TEST_TMPDIR/xdg"
  CONFIG="$XDG_CONFIG_HOME/devclean/config"
}

@test "installs the three commands and the config" {
  run bash "$INSTALLER"
  [ "$status" -eq 0 ]
  [ -x "$DEVCLEAN_BIN_DIR/devclean" ]
  [ -x "$DEVCLEAN_BIN_DIR/git-landed" ]
  [ -x "$DEVCLEAN_BIN_DIR/git-landed-all" ]
  [ -f "$CONFIG" ]
  [[ "$output" == *"Install complete"* ]]
}

@test "re-running keeps the existing config" {
  mkdir -p "$(dirname "$CONFIG")"
  echo 'SKIP="docker"' > "$CONFIG"
  run bash "$INSTALLER"
  [ "$status" -eq 0 ]
  [ "$(cat "$CONFIG")" = 'SKIP="docker"' ]
}

@test "an existing symlink is replaced, its target untouched" {
  mkdir -p "$DEVCLEAN_BIN_DIR"
  echo original > "$BATS_TEST_TMPDIR/target"
  ln -s "$BATS_TEST_TMPDIR/target" "$DEVCLEAN_BIN_DIR/devclean"
  run bash "$INSTALLER"
  [ "$status" -eq 0 ]
  [ ! -L "$DEVCLEAN_BIN_DIR/devclean" ]
  [ "$(cat "$BATS_TEST_TMPDIR/target")" = original ]
}

@test "failed download exits non-zero and installs nothing" {
  export DEVCLEAN_REPO_RAW="file:///nonexistent"
  run bash "$INSTALLER"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Failed to download devclean"* ]]
  [ -z "$(ls -A "$DEVCLEAN_BIN_DIR")" ]
}
