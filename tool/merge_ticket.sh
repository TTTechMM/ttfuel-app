#!/usr/bin/env bash
# Merges a ticket branch into an integration branch, runs every check, and
# pushes. Run from the main checkout.
#
# Usage: tool/merge_ticket.sh <ticket-branch> <integration-branch> "<message>"
#   e.g. tool/merge_ticket.sh ticket/8 spec/1-v1-app "Merge ticket #8: Record a buy"
#
# Exit 0: merged, checked and pushed.
# Exit 2: merge conflict; the merge is left in progress. Resolve and commit,
#         then re-run the same command: the merge is a no-op, the checks run.
# Exit 3: a check failed; the merge commit is local and unpushed.
set -euo pipefail

TICKET="$1"; INTEGRATION="$2"; MESSAGE="$3"
cd "$(dirname "$0")/.."

git fetch -q origin
git switch -q "$INTEGRATION"
git merge -q --ff-only "origin/$INTEGRATION"

if ! git merge -q --no-ff "origin/$TICKET" -m "$MESSAGE

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"; then
  echo "Conflict merging $TICKET. Resolve and commit, then re-run this command to check and push:" >&2
  git diff --name-only --diff-filter=U >&2
  exit 2
fi

check() {
  flutter pub get >/dev/null &&
    flutter gen-l10n >/dev/null 2>&1 &&
    { git diff --quiet lib/l10n || git commit -q -am "Regenerate translations after merging $TICKET"; } &&
    dart run tool/check_strings.dart &&
    flutter analyze &&
    flutter test
}
if ! check; then
  echo "A check failed after merging $TICKET; the merge is local, not pushed." >&2
  exit 3
fi

git push -q origin "$INTEGRATION"
echo "Merged $TICKET into $INTEGRATION and pushed $(git rev-parse --short HEAD)."
