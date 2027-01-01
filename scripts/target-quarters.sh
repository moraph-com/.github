#!/usr/bin/env bash
# Rewrites the Initiative form's "Target quarter" choices so the first is the current quarter,
# followed by the next seven and then "Later". Run by .github/workflows/target-quarters.yml on
# the first day of each quarter; safe to run by hand at any time (it changes nothing when the
# list is already current).
#
#   scripts/target-quarters.sh [YYYY-MM-DD] [form]
#   scripts/target-quarters.sh --first [form]
#
# The date defaults to today (UTC), the form to .github/ISSUE_TEMPLATE/initiative.yml.
# --first prints the form's first choice and changes nothing (the workflow names its branch and
# pull request with it). Either way, a form with no options list under id: quarter exits 65.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
if [[ ${1:-} == --first ]]; then
  form=${2:-$here/../.github/ISSUE_TEMPLATE/initiative.yml}
  first=$(awk '/^ *id: *quarter *$/ { inq = 1 }
    inq && /^ *options: *$/ { o = 1; next }
    o && /^ *- / { sub(/^ *- */, ""); print; exit }
    o { exit }' "$form")
  [[ -n $first ]] || { echo "no options list under id: quarter in $form" >&2; exit 65; }
  printf '%s\n' "$first"
  exit 0
fi
day=${1:-$(date -u +%F)}
form=${2:-$here/../.github/ISSUE_TEMPLATE/initiative.yml}
[[ $day =~ ^([0-9]{4})-([0-9]{2})-[0-9]{2}$ ]] || { echo "not a YYYY-MM-DD date: $day" >&2; exit 64; }
year=${BASH_REMATCH[1]}; month=$((10#${BASH_REMATCH[2]}))
(( month >= 1 && month <= 12 )) || { echo "not a month: $day" >&2; exit 64; }
q=$(( (month - 1) / 3 + 1 ))

quarters=()
for _ in 1 2 3 4 5 6 7 8; do
  quarters+=("$year Q$q")
  if (( q == 4 )); then q=1; year=$((year + 1)); else q=$((q + 1)); fi
done
quarters+=("Later")

# Replace the options list of the dropdown whose id is "quarter", keeping its indentation.
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
QUARTERS=$(printf '%s\n' "${quarters[@]}") awk '
  BEGIN { list = ENVIRON["QUARTERS"] }
  /^ *id: *quarter *$/ { inq = 1 }
  inq && /^ *options: *$/ { print; match($0, /^ */); pad = substr($0, 1, RLENGTH) "  "
    n = split(list, q, "\n"); for (i = 1; i <= n; i++) if (q[i] != "") print pad "- " q[i]
    skip = 1; inq = 0; done = 1; next }
  skip && /^ *- / { next }
  { skip = 0; print }
  END { if (!done) exit 3 }
' "$form" >"$tmp" || { echo "no options list under id: quarter in $form" >&2; exit 65; }

if cmp -s "$tmp" "$form"; then
  echo "unchanged: first choice is already ${quarters[0]}"
else
  cat "$tmp" >"$form"
  echo "updated: ${quarters[0]} to ${quarters[7]}, then Later"
fi
