#!/usr/bin/env bash
# Create the organization's shared labels (.github/labels.json) in every non-archived
# moraph-com repository that lacks them. Existing labels are left as they are.
#
#   scripts/sync-labels.sh            create missing labels
#   scripts/sync-labels.sh --check    only report; exit 1 if any repository lacks one
#
# A repository whose labels cannot be read, or a label that cannot be created, is
# reported as an error and the run goes on to the next one; the script then exits 2.
# Only a label that is really absent from the repository's list counts as missing, so a
# transient API error is never mistaken for one.
#
# Run it as the organization's GitHub App, never a personal account: .github/workflows/sync-labels.yml
# runs it weekly with an App installation token; by hand, use a fleet Mac's gh.
set -euo pipefail

org=moraph-com
here=$(cd "$(dirname "$0")/.." && pwd)
manifest="$here/.github/labels.json"
check=false
[ "${1:-}" = "--check" ] && check=true

repos=$(gh api --paginate "orgs/$org/repos?per_page=100&type=all" -q '.[] | select(.archived | not) | .name')
labels=$(jq -c '.[]' "$manifest")
missing=0
errors=0

for repo in $repos; do
  if ! have=$(gh api --paginate "repos/$org/$repo/labels?per_page=100" -q '.[].name' 2>&1); then
    echo "error: $repo could not list labels: $(tail -n 1 <<<"$have")" >&2
    errors=$((errors + 1))
    continue
  fi
  while IFS= read -r label; do
    name=$(jq -r .name <<<"$label")
    # GitHub label names are case-insensitive.
    if grep -qixF -- "$name" <<<"$have"; then
      continue
    fi
    if $check; then
      echo "missing: $repo $name"
      missing=$((missing + 1))
      continue
    fi
    if out=$(gh api -X POST "repos/$org/$repo/labels" \
      -f name="$name" \
      -f color="$(jq -r .color <<<"$label")" \
      -f description="$(jq -r .description <<<"$label")" 2>&1); then
      echo "created: $repo $name"
    elif grep -q 'already_exists' <<<"$out"; then
      echo "exists: $repo $name"
    else
      echo "error: $repo could not create $name: $(tail -n 1 <<<"$out")" >&2
      errors=$((errors + 1))
    fi
  done <<<"$labels"
done

[ "$missing" -gt 0 ] && echo "$missing labels missing"
if [ "$errors" -gt 0 ]; then
  echo "$errors errors" >&2
  exit 2
fi
if $check && [ "$missing" -gt 0 ]; then
  exit 1
fi
echo "ok"
