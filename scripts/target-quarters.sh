#!/usr/bin/env bash
# Rewrites the Initiative form's "Target quarter" choices so the first is the current quarter,
# followed by the next seven and then "Later". Run by .github/workflows/target-quarters.yml on
# the first day of each quarter; safe to run by hand at any time (it changes nothing when the
# list is already current).
#
#   scripts/target-quarters.sh [YYYY-MM-DD] [form]
#   scripts/target-quarters.sh --first [form]
#   scripts/target-quarters.sh --check [YYYY-MM-DD] [form]
#
# The date defaults to today (UTC), the form to .github/ISSUE_TEMPLATE/initiative.yml.
# --first prints the form's first choice and changes nothing (the workflow names its branch and
# pull request with it). --check changes nothing and exits 1 when the form's first choice is a
# quarter that has already ended by the date: ci.yml runs it on every pull request and push, so a
# quarterly job that never started (Actions down, account locked) still shows up as a red check.
# Either way, a form with no options list under id: quarter exits 65.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
if [[ ${1:-} == --check ]]; then
  day=${2:-$(date -u +%F)}
  form=${3:-$here/../.github/ISSUE_TEMPLATE/initiative.yml}
  [[ $day =~ ^([0-9]{4})-([0-9]{2})-[0-9]{2}$ ]] || { echo "not a YYYY-MM-DD date: $day" >&2; exit 64; }
  now=$(( 10#${BASH_REMATCH[1]} * 4 + (10#${BASH_REMATCH[2]} - 1) / 3 ))
  first=$(bash "$0" --first "$form")
  [[ $first =~ ^([0-9]{4})\ Q([1-4])$ ]] || { echo "first choice is not a quarter: $first" >&2; exit 1; }
  if (( 10#${BASH_REMATCH[1]} * 4 + BASH_REMATCH[2] - 1 < now )); then
    echo "stale: the form's first choice $first has ended; run scripts/target-quarters.sh and open a pull request (the quarterly Target quarters workflow did not)" >&2
    exit 1
  fi
  echo "current: first choice is $first"
  exit 0
fi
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
