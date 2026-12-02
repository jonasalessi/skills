#!/usr/bin/env bash
# PreToolUse hook of the pipeline-reader subagent. Blocks Bash commands that
# write to GitHub or push. It matches patterns, so it stops mistakes and plain
# injected commands; it is not a sandbox.
set -euo pipefail

GH='gh([[:space:]]+(-R|--repo)[[:space:]=]+[^[:space:]]+)?[[:space:]]+'

WRITE_PATTERNS=(
  "${GH}(pr|issue)[[:space:]]+(merge|comment|review|edit|close|reopen|create|ready|lock|unlock|delete|transfer|pin|unpin|develop)"
  "${GH}label[[:space:]]+(create|edit|delete|clone)"
  "${GH}release[[:space:]]+(create|edit|delete|upload|delete-asset)"
  "${GH}workflow[[:space:]]+(run|enable|disable)"
  "${GH}run[[:space:]]+(cancel|rerun|delete)"
  "${GH}repo[[:space:]]+(create|edit|delete|archive|rename|fork|sync|set-default)"
  "${GH}(secret|variable)[[:space:]]+(set|delete)"
  'git[[:space:]]+([^[:space:]]+[[:space:]]+)*push'
)

block() {
  echo "Blocked: $1" >&2
  exit 2
}

read_command() {
  jq -r '.tool_input.command // empty'
}

matches_write_pattern() {
  local pattern
  for pattern in "${WRITE_PATTERNS[@]}"; do
    grep -qE "$pattern" <<<"$1" && return 0
  done
  return 1
}

is_api_write() {
  local command="$1"
  grep -qE "${GH}api" <<<"$command" || return 1
  grep -qiE '(-X|--method)[[:space:]=]*(POST|PUT|PATCH|DELETE)' <<<"$command" && return 0
  if grep -qE "${GH}api[[:space:]]+graphql" <<<"$command"; then
    grep -qi 'mutation' <<<"$command"
    return
  fi
  grep -qE '[[:space:]](-f|-F|--field|--raw-field|--input)([[:space:]=]|$)' <<<"$command"
}

main() {
  command -v jq >/dev/null || block "jq is required by the pipeline-reader guard"
  local command
  command=$(read_command)
  if matches_write_pattern "$command" || is_api_write "$command"; then
    block "pipeline-reader is read-only: report the action instead of running it"
  fi
  exit 0
}

main
