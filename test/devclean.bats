#!/usr/bin/env bats

# Every test uses -n (dry run): nothing is ever cleaned.

setup() {
  SCRIPT="$BATS_TEST_DIRNAME/../bin/devclean"
  export XDG_CONFIG_HOME="$BATS_TEST_TMPDIR/xdg"
  mkdir -p "$XDG_CONFIG_HOME/devclean" "$BATS_TEST_TMPDIR/stubs" "$BATS_TEST_TMPDIR/repos"
  for tool in composer npm git-landed-all; do
    printf '#!/bin/sh\nexit 0\n' > "$BATS_TEST_TMPDIR/stubs/$tool"
    chmod +x "$BATS_TEST_TMPDIR/stubs/$tool"
  done
  # Only the stubs and the system tools: no brew, docker, pnpm or yarn.
  export PATH="$BATS_TEST_TMPDIR/stubs:/usr/bin:/bin"
}

config() { printf '%s\n' "$@" > "$XDG_CONFIG_HOME/devclean/config"; }

@test "dry run prints the commands of installed tools" {
  run "$SCRIPT" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"+ composer clear-cache"* ]]
  [[ "$output" == *"+ npm cache clean --force"* ]]
  [[ "$output" == *"Free space on /:"* ]]
}

@test "tools that are not installed are skipped" {
  run "$SCRIPT" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"-- pnpm: pnpm not installed, skipped"* ]]
  [[ "$output" == *"-- docker: docker not installed, skipped"* ]]
  [[ "$output" != *"+ docker"* ]]
}

@test "steps listed in SKIP are skipped" {
  config 'SKIP="npm"'
  run "$SCRIPT" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"-- npm: skipped (config)"* ]]
  [[ "$output" != *"+ npm"* ]]
  [[ "$output" == *"+ composer clear-cache"* ]]
}

@test "landed step asks per repository by default" {
  config "LANDED_DIRS=(\"$BATS_TEST_TMPDIR/repos\")"
  run "$SCRIPT" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"+ git landed-all -d $BATS_TEST_TMPDIR/repos"* ]]
}

@test "-y removes the confirmations" {
  config "LANDED_DIRS=(\"$BATS_TEST_TMPDIR/repos\")"
  run "$SCRIPT" -n -y
  [ "$status" -eq 0 ]
  [[ "$output" == *"+ git landed-all -y $BATS_TEST_TMPDIR/repos"* ]]
}

@test "missing landed folder warns and is skipped" {
  config 'LANDED_DIRS=("/nonexistent/folder")'
  run "$SCRIPT" -n
  [ "$status" -eq 0 ]
  [[ "$output" == *"warning: /nonexistent/folder not found, skipped"* ]]
  [[ "$output" != *"+ git landed-all"* ]]
}

@test "unknown option prints usage and exits non-zero" {
  run "$SCRIPT" -x
  [ "$status" -eq 2 ]
  [[ "$output" == *"usage: devclean"* ]]
}

@test "broken config fails fast" {
  config 'LANDED_DIRS=('
  run "$SCRIPT" -n
  [ "$status" -ne 0 ]
}
