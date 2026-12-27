#!/usr/bin/env bash
# Runs sync-labels.sh against a fake gh. Three repositories: "flaky" fails to list its
# labels (HTTP 502), "racy" lacks every label but each create answers 422 already_exists,
# "fine" lacks every label and creates them. The run must reach "fine" and exit 2.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cat >"$tmp/gh" <<'GH'
#!/usr/bin/env bash
args="$*"
case "$args" in
  *orgs/moraph-com/repos*) printf 'flaky\nracy\nfine\n' ;;
  *"-X POST repos/moraph-com/racy/labels"*)
    echo '{"message":"Validation Failed","errors":[{"resource":"Label","code":"already_exists","field":"name"}]}'
    echo 'gh: Validation Failed (HTTP 422)' >&2; exit 1 ;;
  *"-X POST repos/moraph-com/fine/labels"*) echo '{}' ;;
  *repos/moraph-com/flaky/labels*) echo 'gh: Bad Gateway (HTTP 502)' >&2; exit 1 ;;
  *repos/moraph-com/*/labels*) printf 'bug\n' ;;
  *) echo "unexpected: $args" >&2; exit 99 ;;
esac
GH
chmod +x "$tmp/gh"
out=$(PATH="$tmp:$PATH" bash "$here/sync-labels.sh" 2>&1); code=$?
n=$(jq length "$here/../.github/labels.json")
fail=0
check() { if eval "$2"; then echo "pass: $1"; else echo "FAIL: $1"; fail=1; fi; }
check "exit 2 on errors"            '[ "$code" -eq 2 ]'
check "502 reported, not missing"   'grep -q "error: flaky could not list labels: gh: Bad Gateway (HTTP 502)" <<<"$out"'
check "422 already_exists is ok"    '[ "$(grep -c "^exists: racy " <<<"$out")" -eq "$n" ]'
check "later repo still synced"     '[ "$(grep -c "^created: fine " <<<"$out")" -eq "$n" ]'
check "one error counted"           'grep -q "^1 errors$" <<<"$out"'
[ "$fail" -eq 0 ] || { echo "$out"; exit 1; }
