#!/usr/bin/env bats

setup() {
  export PATH="$BATS_TEST_DIRNAME/../bin:$PATH"
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
  export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
  export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
  ROOT="$BATS_TEST_TMPDIR/repos"
  REPO="$ROOT/project"
  mkdir -p "$REPO" "$ROOT/clean"
  git -C "$ROOT/clean" init -q -b main
  git -C "$ROOT/clean" commit -q --allow-empty -m init
  git -C "$REPO" init -q -b main
  git -C "$REPO" commit -q --allow-empty -m init
  git -C "$REPO" branch landed-branch
  git -C "$REPO" checkout -q -b wip
  git -C "$REPO" commit -q --allow-empty -m wip
  git -C "$REPO" checkout -q main
}

branches() { git -C "$REPO" for-each-ref --format='%(refname:short)' refs/heads | tr '\n' ' '; }

@test "lists landed branches and deletes nothing by default" {
  run git landed-all "$ROOT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"=== $REPO"* ]]
  [[ "$output" == *"landed-branch"* ]]
  [[ "$(branches)" == "landed-branch main wip " ]]
}

@test "repositories with nothing to clean are not printed" {
  run git landed-all "$ROOT"
  [[ "$output" != *"$ROOT/clean"* ]]
}

@test "-y deletes landed branches and keeps unmerged ones" {
  run git landed-all -y "$ROOT"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Deleted branch landed-branch"* ]]
  [[ "$(branches)" == "main wip " ]]
}

@test "repository hooks and fsmonitor are not executed" {
  marker="$BATS_TEST_TMPDIR/executed"
  printf '#!/bin/sh\ntouch %s\n' "$marker" > "$REPO/.git/hooks/reference-transaction"
  chmod +x "$REPO/.git/hooks/reference-transaction"
  git -C "$REPO" config core.fsmonitor "touch $marker; false"
  rm -f "$marker"
  run git landed-all -y "$ROOT"
  [ "$status" -eq 0 ]
  [ ! -e "$marker" ]
}

@test "unknown option prints usage and exits non-zero" {
  run git landed-all -x
  [ "$status" -eq 2 ]
  [[ "$output" == *"usage: git landed-all"* ]]
}
