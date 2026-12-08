#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RUNTIME="$(realpath "$1")"
TMP="$(mktemp -d '/tmp/helix-llm-tests.XXXXXX')"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin" "$TMP/empty-bin"
MODEL="$TMP/model with spaces.gguf"
printf 'test double only; not a model\n' >"$MODEL"

cat >"$TMP/bin/llama-cli" <<'EOF'
#!/bin/sh
printf 'ARG=<%s>\n' "$@"
EOF
cat >"$TMP/bin/llama" <<'EOF'
#!/bin/sh
printf 'MODERN=<%s>\n' "$@"
EOF
chmod +x "$TMP/bin/llama-cli" "$TMP/bin/llama"

MARKER="$TMP/should-not-run"
python3 - "$MODEL" "$MARKER" "$TMP/run.hlx" <<'PY'
from pathlib import Path
import sys
model, marker, output = sys.argv[1:]
Path(output).write_text(
    f'helix console\nllm "{model}" \'Say "hi"; $(touch {marker})\' 17\n'
)
PY
PATH="$TMP/bin:$PATH" "$RUNTIME" "$TMP/run.hlx" >"$TMP/legacy.out"
grep -Fqx 'ARG=<-m>' "$TMP/legacy.out"
grep -Fqx "ARG=<$MODEL>" "$TMP/legacy.out"
grep -Fqx 'ARG=<-p>' "$TMP/legacy.out"
grep -Fqx "ARG=<Say \"hi\"; \$(touch $MARKER)>" "$TMP/legacy.out"
grep -Fqx 'ARG=<-n>' "$TMP/legacy.out"
grep -Fqx 'ARG=<17>' "$TMP/legacy.out"
grep -Fqx 'ARG=<--simple-io>' "$TMP/legacy.out"
grep -Fqx 'ARG=<--no-display-prompt>' "$TMP/legacy.out"
[[ ! -e "$MARKER" ]]

printf 'helix console\nllm "%s" "default token limit"\n' "$MODEL" >"$TMP/default.hlx"
PATH="$TMP/bin:$PATH" "$RUNTIME" "$TMP/default.hlx" >"$TMP/default.out"
grep -Fqx 'ARG=<128>' "$TMP/default.out"

mv "$TMP/bin/llama-cli" "$TMP/bin/llama-cli-disabled"
PATH="$TMP/bin:$PATH" "$RUNTIME" "$TMP/run.hlx" >"$TMP/modern.out"
grep -Fqx 'MODERN=<cli>' "$TMP/modern.out"
grep -Fqx "MODERN=<$MODEL>" "$TMP/modern.out"
grep -Fqx 'MODERN=<--simple-io>' "$TMP/modern.out"

printf 'helix console\nllm "%s" "missing tools"\n' "$MODEL" >"$TMP/missing-tool.hlx"
if PATH="$TMP/empty-bin" "$RUNTIME" "$TMP/missing-tool.hlx" >"$TMP/missing-tool.out" 2>&1; then
  echo 'ERROR: missing llama.cpp CLI unexpectedly succeeded' >&2
  exit 1
fi
grep -q 'llama.cpp CLI not found' "$TMP/missing-tool.out"

printf 'helix console\nllm "%s/missing.gguf" "missing model"\n' "$TMP" >"$TMP/missing-model.hlx"
if PATH="$TMP/bin:$PATH" "$RUNTIME" "$TMP/missing-model.hlx" >"$TMP/missing-model.out" 2>&1; then
  echo 'ERROR: missing GGUF model file unexpectedly succeeded' >&2
  exit 1
fi
grep -q 'GGUF model file is missing or unreadable' "$TMP/missing-model.out"

for limit in 0 8193; do
  printf 'helix console\nllm "%s" "invalid limit" %s\n' "$MODEL" "$limit" >"$TMP/range.hlx"
  if PATH="$TMP/bin:$PATH" "$RUNTIME" "$TMP/range.hlx" >"$TMP/range.out" 2>&1; then
    echo "ERROR: invalid max_tokens value $limit unexpectedly succeeded" >&2
    exit 1
  fi
done

echo 'Helix GGUF / llama.cpp integration tests: OK'
