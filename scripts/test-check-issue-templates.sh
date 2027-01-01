#!/usr/bin/env bash
# Runs check-issue-templates.rb on each fixture alone: the valid one must pass, each broken one must
# be reported with its reason. Then the real templates must all pass.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
fixtures="$here/fixtures/issue-templates"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fail=0
# fixture file | expected exit | text the output must contain
while IFS='|' read -r file code want; do
  [ -n "$file" ] || continue
  rm -rf "$tmp/d"; mkdir "$tmp/d"; cp "$fixtures/$file" "$tmp/d/"
  out=$(GITHUB_ACTIONS= ruby "$here/check-issue-templates.rb" "$tmp/d" 2>&1); got=$?
  if [ "$got" -eq "$code" ] && grep -qF -- "$want" <<<"$out"; then
    echo "pass: $file"
  else
    echo "FAIL: $file (exit $got, wanted $code and \"$want\"):"; echo "$out"; fail=1
  fi
done <<'EOF'
valid.yml|0|1 templates checked, 0 broken
no-front-matter.md|1|no YAML mapping (.md files need front matter
unknown-type.yml|1|body item 1: unknown type "text"
dropdown-without-options.yml|1|body item 1 (dropdown): needs a non-empty attributes.options list
duplicate-ids.yml|1|repeated body id: summary
duplicate-options.yml|1|body item 1 (dropdown): repeated option: Web
bad-id.yml|1|id "my summary" may only use A-Z, a-z, 0-9, _ and -
markdown-validations.yml|1|validations are not allowed on markdown
unknown-label.md|1|label not in .github/labels.json: needs-triaged
unknown-type.md|1|issue type "Bugg" is not one of the org's types
EOF
out=$(GITHUB_ACTIONS= ruby "$here/check-issue-templates.rb" "$here/../.github/ISSUE_TEMPLATE" 2>&1); got=$?
if [ "$got" -eq 0 ] && grep -qF "7 templates checked, 0 broken" <<<"$out"; then
  echo "pass: .github/ISSUE_TEMPLATE"
else
  echo "FAIL: .github/ISSUE_TEMPLATE (exit $got):"; echo "$out"; fail=1
fi
exit "$fail"
