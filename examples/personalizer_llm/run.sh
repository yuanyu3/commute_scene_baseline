#!/usr/bin/env bash
# Build + run policy personalizer against an OpenAI-compatible API (WSL / Linux).
# Credentials are read by personalizer_llm from agent.env — do not source the file in bash
# (values may contain spaces, e.g. "Bearer sk-...").
#
# DEBUG:
#   PERSONALIZER_DEBUG=1 bash examples/personalizer_llm/run.sh
#   bash examples/personalizer_llm/run.sh --debug
#   bash examples/personalizer_llm/run.sh sa_service/etc/agent.env run_data --debug
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
EXAMPLE="$(cd "$(dirname "$0")" && pwd)"
BUILD="$EXAMPLE/build"
: "${JIUWEN_ROOT:?Set JIUWEN_ROOT to the JiuwenLite Linux SDK (see README.md)}"
JIUWEN_ROOT="$(realpath "$JIUWEN_ROOT")"
JIUWEN_LIB_DIR="$(realpath "${JIUWEN_LIB_DIR:-$JIUWEN_ROOT/lib}")"

ENV_FILE="$ROOT/sa_service/etc/agent.env"
DATA="$EXAMPLE/run_data"
EXTRA_ARGS=()
POS=()
i=1
args=("$@")
while [[ $i -le $# ]]; do
  a="${args[$((i-1))]}"
  case "$a" in
    --debug|-d) EXTRA_ARGS+=(--debug) ;;
    --no-fixture) EXTRA_ARGS+=(--no-fixture) ;;
    --diagnostic-only) EXTRA_ARGS+=(--diagnostic-only) ;;
    --no-tools) EXTRA_ARGS+=(--no-tools) ;;
    --max-turn)
      EXTRA_ARGS+=(--max-turn)
      i=$((i+1))
      if [[ $i -gt $# ]]; then
        echo "ERROR: --max-turn needs a value" >&2
        exit 1
      fi
      EXTRA_ARGS+=("${args[$((i-1))]}")
      ;;
    --system-prompt)
      EXTRA_ARGS+=(--system-prompt)
      i=$((i+1))
      if [[ $i -gt $# ]]; then
        echo "ERROR: --system-prompt needs a value" >&2
        exit 1
      fi
      EXTRA_ARGS+=("${args[$((i-1))]}")
      ;;
    --query-file)
      EXTRA_ARGS+=(--query-file)
      i=$((i+1))
      if [[ $i -gt $# ]]; then
        echo "ERROR: --query-file needs a value" >&2
        exit 1
      fi
      EXTRA_ARGS+=("${args[$((i-1))]}")
      ;;
    *) POS+=("$a") ;;
  esac
  i=$((i+1))
done
if [[ ${#POS[@]} -ge 1 ]]; then ENV_FILE="${POS[0]}"; fi
if [[ ${#POS[@]} -ge 2 ]]; then DATA="${POS[1]}"; fi
if [[ "${PERSONALIZER_DEBUG:-}" == "1" || "${SA_AGENT_DEBUG:-}" == "1" ]]; then
  EXTRA_ARGS+=(--debug)
fi
if [[ "${PERSONALIZER_NO_FIXTURE:-}" == "1" ]]; then
  EXTRA_ARGS+=(--no-fixture)
fi

ENV_FILE="$(realpath "$ENV_FILE")"
DATA="$(realpath -m "$DATA")"
if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing $ENV_FILE" >&2
  exit 1
fi

need() { command -v "$1" >/dev/null || { echo "need $1" >&2; exit 1; }; }
need cmake
if command -v clang++ >/dev/null; then
  CXX=clang++
else
  echo "clang++ not found" >&2
  exit 1
fi

cmake -S "$EXAMPLE" -B "$BUILD" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CXX_COMPILER="$CXX" \
  -DJIUWEN_ROOT="$JIUWEN_ROOT" \
  -DJIUWEN_LIB_DIR="$JIUWEN_LIB_DIR" \
  -DCMAKE_CXX_FLAGS="-stdlib=libc++" \
  -DCMAKE_EXE_LINKER_FLAGS="-stdlib=libc++"

cmake --build "$BUILD" -j"$(nproc 2>/dev/null || echo 4)"

export LD_LIBRARY_PATH="$JIUWEN_LIB_DIR${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
cd "$ROOT"
exec "$BUILD/personalizer_llm" "$ENV_FILE" "$DATA" "${EXTRA_ARGS[@]}"
