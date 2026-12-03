#!/usr/bin/env bash
# Runs the pre-commit and post-commit hooks inside a throwaway repository and checks the stamp.
set -euo pipefail

hook="$(cd "$(dirname "$0")" && pwd)/pre-commit"
repo=$(mktemp -d)
trap 'rm -rf "$repo"' EXIT

fail() { echo "FAIL: $1"; exit 1; }

write_skill() {
  mkdir -p "$repo/workflow/skills/$1"
  printf -- "---\nname: %s\nmetadata:\n  author: x\n%s---\nbody\n" "$1" "$2" \
    > "$repo/workflow/skills/$1/SKILL.md"
}

version_of() {
  grep '^  version: ' "$repo/workflow/skills/$1/SKILL.md" | awk '{print $2}'
}

setup_repo() {
  git -C "$repo" init -q
  git -C "$repo" config user.email t@t; git -C "$repo" config user.name t
  git -C "$repo" config core.hooksPath "$(dirname "$hook")"
  write_skill one "  version: old\n"
  write_skill two ""
  git -C "$repo" add -A && git -C "$repo" commit -qm base
}

test_stamps_staged_only() {
  local base; base=$(git -C "$repo" rev-parse --short HEAD)
  echo change >> "$repo/workflow/skills/one/SKILL.md"
  git -C "$repo" add -A && git -C "$repo" commit -qm change
  [ "$(version_of one)" = "$base" ] || fail "one not stamped with $base"
  [ -z "$(version_of two)" ] || fail "two stamped without change"
}

test_adds_missing_line() {
  local base; base=$(git -C "$repo" rev-parse --short HEAD)
  echo change >> "$repo/workflow/skills/two/SKILL.md"
  git -C "$repo" add -A && git -C "$repo" commit -qm change
  [ "$(version_of two)" = "$base" ] || fail "two missing version line"
  git -C "$repo" diff --quiet HEAD || fail "stamp left the tree dirty"
}

test_stamps_on_reference_change() {
  local base; base=$(git -C "$repo" rev-parse --short HEAD)
  mkdir -p "$repo/workflow/skills/one/references"
  echo step > "$repo/workflow/skills/one/references/mode.md"
  git -C "$repo" add -A && git -C "$repo" commit -qm reference
  [ "$(version_of one)" = "$base" ] || fail "one not stamped on reference change"
  git -C "$repo" diff --quiet HEAD || fail "stamp left the tree dirty"
}

test_stamps_on_reference_deletion() {
  local base; base=$(git -C "$repo" rev-parse --short HEAD)
  git -C "$repo" rm -q "workflow/skills/one/references/mode.md"
  git -C "$repo" commit -qm delete
  [ "$(version_of one)" = "$base" ] || fail "one not stamped on reference deletion"
}

test_keeps_unstaged_hunks_out() {
  local base skill="workflow/skills/one/SKILL.md"
  base=$(git -C "$repo" rev-parse --short HEAD)
  echo unstaged >> "$repo/$skill"
  echo step > "$repo/workflow/skills/one/notes.md"
  git -C "$repo" add "workflow/skills/one/notes.md"
  git -C "$repo" commit -qm partial
  git -C "$repo" show "HEAD:$skill" | grep -q unstaged && fail "unstaged hunk was committed"
  git -C "$repo" show "HEAD:$skill" | grep -q "version: $base" || fail "staged blob not stamped"
  grep -q unstaged "$repo/$skill" || fail "unstaged hunk lost from the tree"
  git -C "$repo" checkout -q -- "$skill"
}

test_message_mentioning_amend_uses_head() {
  local base; base=$(git -C "$repo" rev-parse --short HEAD)
  echo third >> "$repo/workflow/skills/one/notes.md"
  git -C "$repo" add -A && git -C "$repo" commit -qm "explain --amend"
  [ "$(version_of one)" = "$base" ] || fail "message text changed the base"
}

test_pathspec_commit_keeps_index_in_step() {
  echo pathspec >> "$repo/workflow/skills/one/SKILL.md"
  git -C "$repo" commit -qm pathspec -- workflow/skills/one/SKILL.md
  [ -z "$(git -C "$repo" status --short)" ] || fail "index out of step after a pathspec commit"
}

test_ignores_removed_skill() {
  git -C "$repo" rm -rq "workflow/skills/two"
  git -C "$repo" commit -qm remove || fail "commit refused after removing a skill"
}

setup_repo
test_stamps_staged_only
test_adds_missing_line
test_stamps_on_reference_change
test_stamps_on_reference_deletion
test_keeps_unstaged_hunks_out
test_message_mentioning_amend_uses_head
test_pathspec_commit_keeps_index_in_step
test_ignores_removed_skill
echo "ok"
