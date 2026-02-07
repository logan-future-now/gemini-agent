#!/usr/bin/env bash
# gemini-agent.sh — Non-interactive wrapper for gemini-cli with session continuity
# Usage:
#   gemini-agent.sh "prompt"                  # New session
#   gemini-agent.sh "prompt" SESSION_ID       # Resume session
#   gemini-agent.sh --list-sessions           # List sessions
#
# Output: JSON with session_id, response, and stats
# Exit codes: 0=success, 1=error, 2=invalid args

set -euo pipefail

GEMINI_BIN="${GEMINI_BIN:-gemini}"

# Dependency checks
if ! command -v "$GEMINI_BIN" &>/dev/null; then
  echo '{"error": true, "exit_code": 127, "output": "gemini-cli not found. Install: pnpm add -g @google/gemini-cli"}' >&2
  exit 127
fi
if ! command -v jq &>/dev/null; then
  echo '{"error": true, "exit_code": 127, "output": "jq is required but not found. Install: apt install jq"}' >&2
  exit 127
fi

usage() {
  echo "Usage: gemini-agent.sh <prompt> [session_id]"
  echo "       gemini-agent.sh --list-sessions"
  echo ""
  echo "Options:"
  echo "  --model MODEL       Override model (default: gemini's default)"
  echo "  --yolo              Auto-approve all tool actions"
  echo "  --sandbox           Run in sandbox mode"
  echo "  --list-sessions     List available sessions and exit"
  exit 2
}

# Parse args
MODEL=""
YOLO=""
SANDBOX=""
SESSION_ID=""
PROMPT=""
LIST_SESSIONS=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --model)
      MODEL="$2"
      shift 2
      ;;
    --yolo)
      YOLO="--yolo"
      shift
      ;;
    --sandbox)
      SANDBOX="--sandbox"
      shift
      ;;
    --list-sessions)
      LIST_SESSIONS=1
      shift
      ;;
    --help|-h)
      usage
      ;;
    *)
      if [[ -z "$PROMPT" ]]; then
        PROMPT="$1"
      elif [[ -z "$SESSION_ID" ]]; then
        SESSION_ID="$1"
      else
        echo "Error: unexpected argument: $1" >&2
        usage
      fi
      shift
      ;;
  esac
done

# List sessions mode
if [[ -n "$LIST_SESSIONS" ]]; then
  exec "$GEMINI_BIN" --list-sessions
fi

# Validate prompt
if [[ -z "$PROMPT" ]]; then
  echo "Error: prompt is required" >&2
  usage
fi

# Build command
CMD=("$GEMINI_BIN" -p "$PROMPT" -o json)

[[ -n "$MODEL" ]] && CMD+=(-m "$MODEL")
[[ -n "$YOLO" ]] && CMD+=($YOLO)
[[ -n "$SANDBOX" ]] && CMD+=($SANDBOX)
[[ -n "$SESSION_ID" ]] && CMD+=(--resume "$SESSION_ID")

# Run and capture output
OUTPUT=$("${CMD[@]}" 2>/dev/null)
EXIT_CODE=$?

if [[ $EXIT_CODE -ne 0 ]]; then
  echo "{\"error\": true, \"exit_code\": $EXIT_CODE, \"output\": $(echo "$OUTPUT" | jq -Rs .)}" 
  exit 1
fi

# Output the JSON response (gemini-cli already outputs JSON with -o json)
echo "$OUTPUT"
