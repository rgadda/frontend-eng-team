#!/usr/bin/env bash
# bin/append.sh — plugin-scoped memory helper (Phase 2 of the migration).
#
# Append one JSONL record to a memory file. Resolves target under
# $HOME/.claude/memory/<slug>-<hash>/<file>.jsonl so memory survives outside
# the target repo and no per-repo bootstrap is required.
#
# Repo key: basename(git toplevel) + first 8 chars of sha256(toplevel path).
# Example: /Users/foo/code/myapp → myapp-a8f3c91b
# Collision-safe across clones and worktrees; readable when you ls the dir.
#
# Usage:
#   bin/append.sh <file> <phase> <iteration> <status> <summary> [--flags]
#   bin/append.sh --resolve-dir      print memory dir (create if missing)
#
# Flags: --task, --tags, --decisions, --questions, --artifact-ref,
#        --tokens-in, --tokens-out.
#
# See memory/schema.md for the record schema.

set -euo pipefail

TOPLEVEL="$(git rev-parse --show-toplevel 2>/dev/null || echo "")"
if [ -z "$TOPLEVEL" ]; then
  echo "bin/append.sh: not inside a git repo; memory is not available" >&2
  exit 70
fi

SLUG="$(basename "$TOPLEVEL")"
if command -v shasum >/dev/null 2>&1; then
  HASH="$(printf '%s' "$TOPLEVEL" | shasum -a 256 | awk '{print substr($1,1,8)}')"
elif command -v sha256sum >/dev/null 2>&1; then
  HASH="$(printf '%s' "$TOPLEVEL" | sha256sum | awk '{print substr($1,1,8)}')"
else
  HASH="nohash"
fi
REPO_KEY="${SLUG}-${HASH}"
MEM_DIR="${HOME}/.claude/memory/${REPO_KEY}"

if [ "${1:-}" = "--resolve-dir" ]; then
  mkdir -p "$MEM_DIR"
  printf '%s\n' "$MEM_DIR"
  exit 0
fi

if [ "$#" -lt 5 ]; then
  cat <<USAGE >&2
usage: $0 <file> <phase> <iteration> <status> <summary> \
  [--task "..."] [--tags "a,b"] [--decisions "d1|d2"] [--questions "q1|q2"] \
  [--artifact-ref "..."] [--tokens-in n] [--tokens-out n]
       $0 --resolve-dir
USAGE
  exit 64
fi

FILE="$1"; shift
PHASE="$1"; shift
ITER="$1"; shift
STATUS="$1"; shift
SUMMARY="$1"; shift

TASK=""
TAGS=""
DECISIONS=""
QUESTIONS=""
ARTIFACT_REF=""
TOK_IN=""
TOK_OUT=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --task) TASK="$2"; shift 2 ;;
    --tags) TAGS="$2"; shift 2 ;;
    --decisions) DECISIONS="$2"; shift 2 ;;
    --questions) QUESTIONS="$2"; shift 2 ;;
    --artifact-ref) ARTIFACT_REF="$2"; shift 2 ;;
    --tokens-in) TOK_IN="$2"; shift 2 ;;
    --tokens-out) TOK_OUT="$2"; shift 2 ;;
    *) echo "unknown flag: $1" >&2; exit 64 ;;
  esac
done

TS="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
BRANCH="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "detached")"

if [ -n "$TASK" ]; then
  NORM_TASK="$(printf '%s' "$TASK" | tr '[:upper:]' '[:lower:]' | tr -s '[:space:]' ' ')"
  if command -v shasum >/dev/null 2>&1; then
    TASK_ID="sha256:$(printf '%s' "$NORM_TASK" | shasum -a 256 | awk '{print $1}')"
  elif command -v sha256sum >/dev/null 2>&1; then
    TASK_ID="sha256:$(printf '%s' "$NORM_TASK" | sha256sum | awk '{print $1}')"
  else
    TASK_ID="sha256:unavailable"
  fi
else
  TASK_ID=""
fi

json_escape() {
  local s=$1
  s=${s//\\/\\\\}
  s=${s//\"/\\\"}
  # shellcheck disable=SC1003
  s=${s//$'\t'/\\t}
  s=${s//$'\r'/\\r}
  s=${s//$'\n'/\\n}
  printf '%s' "$s"
}

pipe_to_json_array() {
  local raw=$1
  if [ -z "$raw" ]; then printf '[]'; return; fi
  local first=1
  printf '['
  IFS='|' read -r -a parts <<< "$raw"
  for p in "${parts[@]}"; do
    if [ $first -eq 0 ]; then printf ','; fi
    printf '"%s"' "$(json_escape "$p")"
    first=0
  done
  printf ']'
}

csv_to_json_array() {
  local raw=$1
  if [ -z "$raw" ]; then printf '[]'; return; fi
  local first=1
  printf '['
  IFS=',' read -r -a parts <<< "$raw"
  for p in "${parts[@]}"; do
    p="${p#"${p%%[![:space:]]*}"}"
    p="${p%"${p##*[![:space:]]}"}"
    if [ $first -eq 0 ]; then printf ','; fi
    printf '"%s"' "$(json_escape "$p")"
    first=0
  done
  printf ']'
}

DECISIONS_JSON="$(pipe_to_json_array "$DECISIONS")"
QUESTIONS_JSON="$(pipe_to_json_array "$QUESTIONS")"
TAGS_JSON="$(csv_to_json_array "$TAGS")"

ESC_SUMMARY="$(json_escape "$SUMMARY")"
ESC_BRANCH="$(json_escape "$BRANCH")"
ESC_PHASE="$(json_escape "$PHASE")"
ESC_STATUS="$(json_escape "$STATUS")"
ESC_ARTIFACT="$(json_escape "$ARTIFACT_REF")"

tok_in_field="null"; [ -n "$TOK_IN" ] && tok_in_field="$TOK_IN"
tok_out_field="null"; [ -n "$TOK_OUT" ] && tok_out_field="$TOK_OUT"

RECORD=$(printf '{"ts":"%s","branch":"%s","task_id":"%s","phase":"%s","iteration":%s,"status":"%s","summary":"%s","key_decisions":%s,"open_questions":%s,"tags":%s,"artifact_ref":"%s","tokens_in":%s,"tokens_out":%s}' \
  "$TS" "$ESC_BRANCH" "$TASK_ID" "$ESC_PHASE" "$ITER" "$ESC_STATUS" "$ESC_SUMMARY" \
  "$DECISIONS_JSON" "$QUESTIONS_JSON" "$TAGS_JSON" "$ESC_ARTIFACT" "$tok_in_field" "$tok_out_field")

case "$RECORD" in
  *$'\n'*) echo "bin/append.sh: record contains newline; refusing to append" >&2; exit 65 ;;
esac

if command -v python3 >/dev/null 2>&1; then
  if ! printf '%s' "$RECORD" | python3 -c 'import json,sys; json.loads(sys.stdin.read())' >/dev/null 2>&1; then
    echo "bin/append.sh: record is not valid JSON; refusing to append" >&2
    exit 65
  fi
fi

mkdir -p "$MEM_DIR"
TARGET="${MEM_DIR}/${FILE}"
printf '%s\n' "$RECORD" >> "$TARGET"
