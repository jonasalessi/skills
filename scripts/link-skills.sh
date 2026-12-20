#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
skills_source_dir="${SKILLS_SOURCE_DIR:-$repo_root/skills}"
target_dirs=("$HOME/.agents/skills" "$HOME/.claude/skills")

is_skill() {
  [ -f "$1/SKILL.md" ]
}

path_exists() {
  [ -e "$1" ] || [ -L "$1" ]
}

link_skill() {
  local skill_dir="$1"
  local target_dir="$2"
  local link_path="$target_dir/$(basename "$skill_dir")"

  if path_exists "$link_path"; then
    echo "skip   $link_path (already present)"
    return
  fi

  ln -s "$skill_dir" "$link_path"
  echo "linked $link_path -> $skill_dir"
}

link_all_skills_into() {
  local target_dir="$1"
  mkdir -p "$target_dir"

  for skill_dir in "$skills_source_dir"/*/; do
    skill_dir="${skill_dir%/}"
    is_skill "$skill_dir" && link_skill "$skill_dir" "$target_dir"
  done
  return 0
}

for target_dir in "${target_dirs[@]}"; do
  link_all_skills_into "$target_dir"
done
