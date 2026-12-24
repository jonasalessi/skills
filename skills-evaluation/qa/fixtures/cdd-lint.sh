#!/bin/bash
# Fetches cdd-lint as it was right before v0.6.0, without any later commit, tag or remote. usage: cdd-lint.sh <new folder>
set -euo pipefail
OUT=$1; [ -e "$OUT" ] && { echo "exists: $OUT"; exit 1; }
NEW="$OUT.new-$$"
git clone -q --no-tags --single-branch --branch main https://github.com/jonasalessi/cdd-lint "$NEW"
cd "$NEW"
git fetch -q origin refs/tags/v0.5.0:refs/tags/v0.5.0
git tag -f v0.5.0 "v0.5.0^{commit}" > /dev/null
git checkout -q -B main cdbf0418c45fee3e626dde47544edd2fb3ba1a51
git remote remove origin
rm -f .git/FETCH_HEAD .git/ORIG_HEAD
git reflog expire --expire=now --all && git gc -q --prune=now
[ "$(git rev-parse 'v0.5.0^{commit}')" = 330c7db9ea88ee5864f0e86eded007117a292c9d ] || { echo "unexpected v0.5.0"; exit 1; }
[ "$(git log --all --format=%H | head -1)" = "$(git rev-parse HEAD)" ] || { echo "later commits are left"; exit 1; }
# the linter that `make check` would download; the samples can't reach GitHub
version=$(sed -n 's/^GOLANGCI_LINT_VERSION[ ?:]*= *//p' Makefile)
curl -sSfL https://golangci-lint.run/install.sh | sh -s -- -b bin "$version"
mv "$NEW" "$OUT"; echo "cdd-lint ready"
