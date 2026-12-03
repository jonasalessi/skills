#!/usr/bin/env bash
# Feeds hook JSON to pipeline-reader-guard.sh and checks what it allows and blocks.
set -euo pipefail

guard="$(cd "$(dirname "$0")" && pwd)/pipeline-reader-guard.sh"
failures=0

exit_code_for() {
  jq -n --arg cmd "$1" '{tool_input: {command: $cmd}}' |
    bash "$guard" 2>/dev/null && echo 0 || echo $?
}

expect() {
  local wanted="$1" command="$2" actual
  actual=$(exit_code_for "$command")
  if [ "$actual" != "$wanted" ]; then
    echo "FAIL: expected $wanted, got $actual: $command"
    failures=$((failures + 1))
  fi
}

allowed() { expect 0 "$1"; }
blocked() { expect 2 "$1"; }

allowed 'gh pr view 42 --json title,body'
allowed 'gh pr diff 42'
allowed 'gh pr checks 42 --watch'
allowed 'gh issue view 12 --comments'
allowed 'gh repo view --json defaultBranchRef'
allowed 'gh label list'
allowed 'gh api repos/o/r/commits/abc/check-runs'
allowed "gh api graphql -f query='{ repository(owner:\"o\", name:\"r\") { id } }'"
allowed 'git log --oneline -50'
allowed 'git worktree add /tmp/wt/pr-42 abc123'
allowed 'echo "push the button"'
allowed 'grep -rn "push" .github/workflows'
allowed 'git stash push -m scratch'
allowed 'gh api -X GET repos/o/r && gh api repos/o/r/pulls/42/files'
allowed 'gh pr view 42 --json comments'
allowed 'ssh pr merge'
allowed 'git log --oneline | grep push'
allowed 'gh pr list --search "merge"'
allowed 'gh pr view 42 --json title | grep close'
allowed 'gh api -X GET search/issues -f q=repo:o/r'

blocked 'gh pr merge 42 --squash'
blocked 'gh -R o/r pr comment 42 --body hi'
blocked 'gh issue edit 12 --add-label approved'
blocked 'gh issue close 12'
blocked 'gh label create approved'
blocked 'gh release create v1.0.0'
blocked 'gh workflow run release.yml'
blocked 'gh api -X POST repos/o/r/issues/12/comments'
blocked 'gh api --method=delete repos/o/r/labels/x'
blocked 'gh api repos/o/r/issues/12/comments -f body=hi'
blocked "gh api graphql -f query='mutation { addComment(input:{}) { clientMutationId } }'"
blocked 'git push origin main'
blocked 'git -C /repo push --force'
blocked 'cd /tmp && gh pr review 42 --approve'
blocked 'gh pr -R o/r merge 42'
blocked 'gh pr update-branch 42'
blocked $'gh pr \\\nmerge 42'
blocked 'echo ok; git push origin main'
blocked 'x=$(gh issue comment 12 --body hi)'
blocked 'sudo gh pr merge 42'
blocked 'GH_REPO=o/r gh pr merge 42'
blocked '/usr/bin/gh pr merge 42'
blocked 'bash -c "gh pr merge 42"'
blocked "sh -c 'git push origin main'"
blocked 'env gh pr merge 42'
blocked 'command gh pr merge 42'
blocked 'time gh pr merge 42'
blocked 'echo 42 | xargs gh pr merge'
blocked 'echo `gh pr merge 42`'
blocked 'if true; then gh pr merge 42; fi'
blocked '/usr/bin/git push origin main'
blocked 'git stash push && git push'
blocked 'gh api -X GET repos/o/r && gh api repos/o/r/issues/1/comments -f body=x'
blocked 'gh api -X GET -X POST repos/o/r/issues/1/comments'
blocked 'grep -rn "git push" .github/workflows'

if [ "$(echo 'not json' | bash "$guard" 2>/dev/null; echo $?)" != 2 ]; then
  echo "FAIL: input that is not JSON was not blocked"
  failures=$((failures + 1))
fi

if [ "$failures" -ne 0 ]; then
  echo "$failures failure(s)"
  exit 1
fi
echo "ok"
