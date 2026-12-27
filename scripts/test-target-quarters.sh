#!/usr/bin/env bash
# Runs target-quarters.sh on copies of the Initiative form for dates across a year boundary.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
form="$here/../.github/ISSUE_TEMPLATE/initiative.yml"
choices() { awk '/id: *quarter/{q=1} q&&/options:/{o=1;next} o&&/^ *- /{sub(/^ *- /,"");printf "%s|",$0;next} o{exit}' "$1"; }
fail=0
check() { if eval "$2"; then echo "pass: $1"; else echo "FAIL: $1"; fail=1; fi; }
cp "$form" "$tmp/a.yml"; bash "$here/target-quarters.sh" 2027-01-01 "$tmp/a.yml" >/dev/null
check "Q1 2027 rolls forward"   '[ "$(choices "$tmp/a.yml")" = "2027 Q1|2027 Q2|2027 Q3|2027 Q4|2028 Q1|2028 Q2|2028 Q3|2028 Q4|Later|" ]'
cp "$form" "$tmp/b.yml"; bash "$here/target-quarters.sh" 2029-11-30 "$tmp/b.yml" >/dev/null
check "Q4 wraps the year"       '[ "$(choices "$tmp/b.yml")" = "2029 Q4|2030 Q1|2030 Q2|2030 Q3|2030 Q4|2031 Q1|2031 Q2|2031 Q3|Later|" ]'
check "nothing else changes"    '[ "$(grep -vE "^ +- (20[0-9]{2} Q[1-4]|Later)$" "$form")" = "$(grep -vE "^ +- (20[0-9]{2} Q[1-4]|Later)$" "$tmp/b.yml")" ]'
out=$(bash "$here/target-quarters.sh" 2029-10-01 "$tmp/b.yml")
check "second run is a no-op"   'grep -q "^unchanged" <<<"$out"'
bash "$here/target-quarters.sh" 2029-13-01 "$tmp/b.yml" 2>/dev/null; code=$?
check "bad date refused"        '[ "$code" -eq 64 ]'
exit "$fail"
