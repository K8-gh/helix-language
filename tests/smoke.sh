#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RUNTIME="$(realpath "$1")"
TMP="$(mktemp --suffix=.hlx)"
TEST_DIR="$(mktemp -d '/tmp/helix-0.11.1_echo-tests.XXXXXX')"
trap 'rm -f "$TMP" "$TMP.out"; rm -rf "$TEST_DIR"' EXIT

[[ "$("$RUNTIME" --version)" == "Helix 0.11.1_echo (x86-64 NASM runtime)" ]]
"$RUNTIME" --help | grep -q 'llm'

cat >"$TMP" <<'EOF'
helix console
cell total := 0
cell i := 1
while i <= 5
    total := total + i
    i := i + 1
end
assert total == 15
pulse "sum"
pulse total
pulse gcd(48, 18)
EOF
basic="$("$RUNTIME" "$TMP")"
[[ "$basic" == $'sum\n15\n6' ]]

input_output="$(printf '13\n' | "$RUNTIME" "$ROOT/examples/desktop_app.hlx")"
grep -Fxq 'Square a number' <<<"$input_output"
grep -Fxq 'Enter an integer and press Enter:' <<<"$input_output"
grep -Fxq 'Result:' <<<"$input_output"
grep -Fxq '169' <<<"$input_output"

cat >"$TMP" <<'EOF'
helix console
cell total := 0
cell assigned := 1
assigned = assigned + 1
assert assigned == 2
for i := 1; i <= 5; i := i + 1
    total := total + i
end
assert total == 15
cell zero_runs := 0
for z := 5; z < 5; z := z + 1
    zero_runs := zero_runs + 1
end
assert zero_runs == 0
for never := 1; never < 1; never := 1 / 0
    pulse "ERROR: zero-iteration update ran"
end
cell continue_total := 0
for c := 0; c < 5; c := c + 1
    if c == 2
        continue
    else
        continue_total := continue_total + c
    end
end
assert continue_total == 8
cell break_else := 0
for b := 0; b < 5; b := b + 1
    if b == 2
        break
        pulse "ERROR: code after break ran"
    else
        break_else := break_else + 1
    end
end
assert b == 2
assert break_else == 2
cell outer_runs := 0
cell inner_runs := 0
for outer := 0; outer < 3; outer := outer + 1
    for inner := 0; inner < 4; inner := inner + 1
        inner_runs := inner_runs + 1
        break
    end
    outer_runs := outer_runs + 1
end
assert outer_runs == 3
assert inner_runs == 3
cell inactive_break_runs := 0
while inactive_break_runs < 3
    if false
        break
    end
    inactive_break_runs := inactive_break_runs + 1
end
assert inactive_break_runs == 3
cell while_i := 0
cell while_total := 0
while while_i < 5
    while_i := while_i + 1
    if while_i == 2
        continue
    end
    if while_i == 4
        break
    end
    while_total := while_total + while_i
end
assert while_i == 4
assert while_total == 4
cell running := 1
if true
    pulse "true-ok"
end
if false
    pulse "ERROR: false branch ran"
else
    pulse "false-ok"
end
while running
    pulse "truthy-loop-ok"
    running := 0
end
if logical_and(true, is_prime(13)) == true
    pulse "boolean-ok"
end
EOF
flow="$("$RUNTIME" "$TMP")"
for expected in true-ok false-ok truthy-loop-ok boolean-ok; do
  grep -Fxq "$expected" <<<"$flow"
done
if grep -q 'ERROR:' <<<"$flow"; then
  echo 'ERROR: control-flow regression failed' >&2
  exit 1
fi

cat >"$TMP" <<EOF
helix console
spawn dir nested "$TEST_DIR"
spawn file log.txt "$TEST_DIR/nested" "first line\\nsecond line\\n"
append file "$TEST_DIR/nested/log.txt" "third line\\n"
pulse file_exists("$TEST_DIR/nested/log.txt")
pulse file_exists("$TEST_DIR/missing.txt")
read file "$TEST_DIR/nested/log.txt"
EOF
fs_output="$("$RUNTIME" "$TMP")"
grep -q '^Created:' <<<"$fs_output"
grep -q '^Written to file:' <<<"$fs_output"
grep -Fxq '1' <<<"$fs_output"
grep -Fxq '0' <<<"$fs_output"
grep -Fq $'first line\nsecond line\nthird line' <<<"$fs_output"
[[ -f "$TEST_DIR/nested/log.txt" ]]

cat >"$TMP" <<EOF
helix console
spawn file log.txt "$TEST_DIR/nested" "must not overwrite"
EOF
duplicate_output="$("$RUNTIME" "$TMP")"
grep -q 'spawn failed' <<<"$duplicate_output"
[[ "$(cat "$TEST_DIR/nested/log.txt")" == $'first line\nsecond line\nthird line' ]]

cat >"$TMP" <<EOF
helix console
remove file "$TEST_DIR/nested/log.txt"
pulse file_exists("$TEST_DIR/nested/log.txt")
EOF
remove_output="$("$RUNTIME" "$TMP")"
grep -q '^Removed file:' <<<"$remove_output"
[[ "$(tail -n 1 <<<"$remove_output")" == '0' ]]
[[ ! -e "$TEST_DIR/nested/log.txt" ]]

cat >"$TMP" <<'EOF'
helix console
cell id := 7
cell score := -42
spawn dir "demo_{id}" .
spawn file "record_{id}.txt" "demo_{id}" "score={score}\n"
append file "demo_{id}/record_{id}.txt" "id={id}; json={{\"n\": {score}}}\n"
pulse file_exists("demo_{id}/record_{id}.txt")
read file "demo_{id}/record_{id}.txt"
remove file "demo_{id}/record_{id}.txt"
pulse file_exists("demo_{id}/record_{id}.txt")
EOF
template_output="$(cd "$TEST_DIR" && "$RUNTIME" "$TMP")"
grep -q '^Created:' <<<"$template_output"
grep -Fxq 'score=-42' <<<"$template_output"
grep -Fxq 'id=7; json={"n": -42}' <<<"$template_output"
grep -Fxq '1' <<<"$template_output"
grep -Fxq '0' <<<"$template_output"
[[ ! -e "$TEST_DIR/demo_7/record_7.txt" ]]

cat >"$TEST_DIR/index.hlx" <<'EOF'
helix console
pulse "module-ok"
EOF
cat >"$TEST_DIR/main.hlx" <<'EOF'
helix console
bridge helix "index.hlx"
pulse "main-ok"
EOF
module_output="$(cd "$TEST_DIR" && "$RUNTIME" main.hlx)"
grep -Fxq 'module-ok' <<<"$module_output"
grep -Fxq 'main-ok' <<<"$module_output"

cat >"$TMP" <<'EOF'
helix console
cell result := 1
dialog result "Title" "Message"
pulse result
EOF
dialog_fallback="$("$RUNTIME" "$TMP")"
grep -q 'requires a graphical Helix App host' <<<"$dialog_fallback"
grep -Fxq '0' <<<"$dialog_fallback"

cat >"$TMP" <<'EOF'
helix console
assert false
pulse "unreachable"
EOF
if "$RUNTIME" "$TMP" >"$TMP.out" 2>&1; then
  echo 'ERROR: a failed assertion must return a non-zero status' >&2
  exit 1
fi
grep -Fq 'assertion failed' "$TMP.out"

cat >"$TMP" <<'EOF'
helix console
cell n := 7
pulse -n
pulse -(n + 2)
pulse average(9223372036854775807, 9223372036854775807)
pulse average(1, -2)
pulse average(-9223372036854775808, 9223372036854775807)
pulse -9223372036854775808
EOF
limits_output="$("$RUNTIME" "$TMP")"
[[ "$limits_output" == $'-7\n-9\n9223372036854775807\n0\n0\n-9223372036854775808' ]]

cat >"$TMP" <<'EOF'
helix console
sense value
pulse value
EOF
if printf '9223372036854775808\n' | "$RUNTIME" "$TMP" >"$TMP.out" 2>&1; then
  echo 'ERROR: sense accepted a positive signed 64-bit overflow' >&2
  exit 1
fi
grep -q 'expected a signed whole number' "$TMP.out"

cat >"$TMP" <<'EOF'
helix console
cell original := 12
test rollback
original := 99
cell temporary := 1
assert original == 99
endtest
pulse original
EOF
[[ "$("$RUNTIME" "$TMP")" == '12' ]]
test_output="$("$RUNTIME" --test "$TMP")"
grep -q '^Running test: rollback$' <<<"$test_output"
grep -q '^Passed test: rollback$' <<<"$test_output"
[[ "$(tail -n 1 <<<"$test_output")" == '12' ]]

cat >"$TMP" <<'EOF'
helix console
test effects
bridge python "not-run.py"
endtest
EOF
if "$RUNTIME" --test "$TMP" >"$TMP.out" 2>&1; then
  echo 'ERROR: external bridge ran inside an isolated test block' >&2
  exit 1
fi
grep -q 'syntax error' "$TMP.out"

for bad_source in \
  $'not-a-helix-header\npulse 1\n' \
  $'helix console\nprint(1)\n' \
  $'helix console\ncell n := 1 / 0\n' \
  $'helix console\nif true\npulse 1\n' \
  $'helix console\nend\n' \
  $'helix console\npulse 2 typo\n' \
  $'helix console\ncell n := 2 typo\n' \
  $'helix console\npulse 9223372036854775808\n' \
  $'helix console\nbreak\n' \
  $'helix console\ncontinue\n' \
  $'helix console\nfor i := 0 i < 3; i := i + 1\nend\n' \
  $'helix console\nfor i := 0; i < 3; i = i + 1\nend\n' \
  $'helix console\nfor i := 0; i < 3; i := i + 1\n' \
  $'helix console\nfor i := 0; i < 3; i := i + 1;\nend\n' \
  $'helix console\nwhile true\nbreak extra\nend\n'; do
  printf '%s' "$bad_source" >"$TMP"
  if "$RUNTIME" "$TMP" >"$TMP.out" 2>&1; then
    echo 'ERROR: invalid source unexpectedly succeeded' >&2
    exit 1
  fi
done

cat >"$TMP" <<'EOF'
helix console windows
pulse 7
EOF
if "$RUNTIME" "$TMP" >"$TMP.out" 2>&1; then
  echo 'ERROR: Windows console backend must be rejected by the Linux runtime' >&2
  exit 1
fi
grep -q 'not available on this OS' "$TMP.out"

printf 'Helix 0.11.1_echo language, overflow, parser, test-block, file, module, dialog and assertion tests: OK\n'
