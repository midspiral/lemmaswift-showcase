#!/usr/bin/env bash
set -euo pipefail

# Runs LemmaSwift verification across the brownfield validation repos in validation/repos/.
# Usage:
#   ./validation/run-validation.sh [--mode check|verify-all] [repo-name ...]
#
# Modes:
#   check       Runs `lemmaswift check --config <lemmaswift.toml>` directly (fast, no mutations unless check succeeds).
#   verify-all  Runs each repo's own `verify-all.sh` (or `lemmaswift check` if none exists).

VAL_DIR="$(cd "$(dirname "$0")" && pwd)"
SHOWCASE_ROOT="$(cd "$VAL_DIR/.." && pwd)"
REPOS_DIR="$VAL_DIR/repos"
LOGS_DIR="$VAL_DIR/logs/brownfield"
mkdir -p "$LOGS_DIR" /tmp/clang-cache /tmp/ls-build-cache/clang

export LEMMASWIFT="${LEMMASWIFT:-$SHOWCASE_ROOT/../LemmaSwift/tools/.build/debug/lemmaswift}"
export LEMMASWIFT_BIN="$LEMMASWIFT"
export LEMMASWIFT_DAFNY="${LEMMASWIFT_DAFNY:-$(command -v dafny || echo /opt/homebrew/bin/dafny)}"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-/tmp/clang-cache}"
export SWIFT_MODULECACHE_PATH="${SWIFT_MODULECACHE_PATH:-/tmp/clang-cache}"
export PATH="$(dirname "$LEMMASWIFT"):$PATH"

MODE="check"
TARGETS=()
while (( $# > 0 )); do
  case "$1" in
    --mode)
      MODE="$2"
      shift 2
      ;;
    *)
      TARGETS+=("$1")
      shift
      ;;
  esac
done

if [[ ! -x "$LEMMASWIFT" ]]; then
  echo "ERROR: lemmaswift binary not found at $LEMMASWIFT" >&2
  exit 1
fi

if (( ${#TARGETS[@]} == 0 )); then
  while IFS= read -r name; do
    TARGETS+=("$name")
  done < <(python3 -c 'import json,sys; print("\n".join(r["name"] for r in json.load(open(sys.argv[1]))["repos"]))' "$VAL_DIR/manifest.json")
fi

printf "%-36s %-12s %-10s %-8s %10s %7s\n" "REPO" "BRANCH" "SHA" "STATUS" "VERIFIED" "TIME"
printf "%-36s %-12s %-10s %-8s %10s %7s\n" "----" "------" "---" "------" "--------" "----"

pass_count=0
fail_count=0

for name in "${TARGETS[@]}"; do
  repo_path="$REPOS_DIR/$name"
  if [[ ! -e "$repo_path" ]]; then
    printf "%-36s %-12s %-10s %-8s %10s %7s\n" "$name" "-" "-" "MISSING" "-" "-"
    fail_count=$((fail_count + 1))
    continue
  fi
  real_path="$(readlink -f "$repo_path")"
  branch="$(git -C "$real_path" rev-parse --abbrev-ref HEAD 2>/dev/null || echo "?")"
  sha="$(git -C "$real_path" rev-parse --short HEAD 2>/dev/null || echo "?")"
  cfg_rel="$(python3 -c 'import json,sys; m={r["name"]:r for r in json.load(open(sys.argv[1]))["repos"]}; print(m[sys.argv[2]]["configPath"])' "$VAL_DIR/manifest.json" "$name")"
  vscript="$(python3 -c 'import json,sys; m={r["name"]:r for r in json.load(open(sys.argv[1]))["repos"]}; print(m[sys.argv[2]]["verifyScript"] or "")' "$VAL_DIR/manifest.json" "$name")"
  log="$LOGS_DIR/$name.$MODE.log"
  start_ts="$(date +%s)"
  rc=0
  if [[ "$MODE" == "verify-all" && -n "$vscript" && -x "$real_path/$vscript" ]]; then
    (cd "$real_path" && "./$vscript") >"$log" 2>&1 || rc=$?
  else
    (cd "$real_path" && "$LEMMASWIFT" check --config "$real_path/$cfg_rel") >"$log" 2>&1 || rc=$?
  fi
  end_ts="$(date +%s)"
  elapsed="$((end_ts - start_ts))s"
  verified="$((grep -oE '[0-9]+ verified' "$log" || true) | awk '{s+=$1} END {print s+0}')"
  if [[ "$rc" -eq 0 ]]; then
    status="PASS"
    pass_count=$((pass_count + 1))
  else
    status="FAIL($rc)"
    fail_count=$((fail_count + 1))
  fi
  printf "%-36s %-12s %-10s %-8s %10s %7s\n" "$name" "$branch" "$sha" "$status" "$verified" "$elapsed"
done

echo ""
echo "Summary ($MODE): $pass_count passed, $fail_count failed (logs in $LOGS_DIR)"
[[ "$fail_count" -eq 0 ]]
