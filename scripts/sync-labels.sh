#!/usr/bin/env bash
# Create the organization's shared labels (.github/labels.json) in every non-archived
# moraph-com repository that lacks them. Existing labels are left as they are.
#
#   scripts/sync-labels.sh            create missing labels
#   scripts/sync-labels.sh --check    only report; exit 1 if any repository lacks one
#
# Run it as the organization's GitHub App (a fleet Mac's gh), never a personal account.
set -euo pipefail

org=moraph-com
here=$(cd "$(dirname "$0")/.." && pwd)
manifest="$here/.github/labels.json"
check=false
[ "${1:-}" = "--check" ] && check=true

repos=$(gh api --paginate "orgs/$org/repos?per_page=100&type=all" -q '.[] | select(.archived | not) | .name')
labels=$(jq -c '.[]' "$manifest")
missing=0

for repo in $repos; do
  while IFS= read -r label; do
    name=$(jq -r .name <<<"$label")
    enc=$(jq -rn --arg n "$name" '$n | @uri')
    if gh api "repos/$org/$repo/labels/$enc" --silent 2>/dev/null; then
      continue
    fi
    if $check; then
      echo "missing: $repo $name"
      missing=$((missing + 1))
      continue
    fi
    gh api -X POST "repos/$org/$repo/labels" \
      -f name="$name" \
      -f color="$(jq -r .color <<<"$label")" \
      -f description="$(jq -r .description <<<"$label")" --silent
    echo "created: $repo $name"
  done <<<"$labels"
done

if $check && [ "$missing" -gt 0 ]; then
  echo "$missing labels missing"
  exit 1
fi
echo "ok"
