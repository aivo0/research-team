#!/usr/bin/env bash
#
# Runs research-team cycles in a loop. Each cycle launches a fresh Claude Code
# session (clean context) via `claude -p`.
#
# Usage:
#   bash research-loop.sh [--max-cycles N] [--focus "area"]
#
# Options:
#   --max-cycles N   Stop after N cycles (default: unlimited)
#   --focus "area"   Focus area for the FIRST cycle only; subsequent cycles
#                    auto-detect from the previous cycle's review
#
set -euo pipefail

MAX_CYCLES=0   # 0 = unlimited
FOCUS=""
STATE_FILE=".research/state.json"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --max-cycles) MAX_CYCLES="$2"; shift 2 ;;
    --focus)      FOCUS="$2";      shift 2 ;;
    *)            echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

iterations=0
while true; do
  iterations=$((iterations + 1))

  if [[ "$MAX_CYCLES" -gt 0 && "$iterations" -gt "$MAX_CYCLES" ]]; then
    echo "=== Reached max cycles ($MAX_CYCLES). Stopping. ==="
    break
  fi

  # Read the actual cycle number from state.json
  if [[ -f "$STATE_FILE" ]]; then
    NEXT_CYCLE=$(python3 -c "import json; s=json.load(open('$STATE_FILE')); print(s.get('last_completed_cycle',0)+1)" 2>/dev/null || echo "?")
  else
    NEXT_CYCLE="1"
  fi

  echo ""
  echo "=== Starting research cycle $NEXT_CYCLE (iteration $iterations, $(date -Iseconds)) ==="

  # Build the prompt — pass focus only on the first cycle
  PROMPT="/research-team:run"
  if [[ "$iterations" -eq 1 && -n "$FOCUS" ]]; then
    PROMPT="/research-team:run $FOCUS"
  fi

  # Run a fresh Claude session. -p sends the prompt and exits.
  # --dangerously-skip-permissions is required for non-interactive tool use.
  if claude -p --dangerously-skip-permissions "$PROMPT"; then
    echo "=== Claude session exited successfully ($(date -Iseconds)) ==="
  else
    echo "=== Claude session exited with error (code $?) ($(date -Iseconds)) ==="
  fi

  # Check state.json for failures before continuing
  if [[ -f "$STATE_FILE" ]]; then
    PHASE=$(python3 -c "import json,sys; print(json.load(open('$STATE_FILE'))['current_phase'])" 2>/dev/null || echo "unknown")
    if [[ "$PHASE" == "failed" ]]; then
      echo "=== State is 'failed'. Stopping loop. Run /research-team:resume to investigate. ==="
      exit 1
    fi
  else
    echo "=== Warning: $STATE_FILE not found. Continuing anyway. ==="
  fi

  # Commit all changes after each cycle (the LLM can't be trusted to do this)
  COMPLETED=$(python3 -c "import json; s=json.load(open('$STATE_FILE')); print(s.get('last_completed_cycle',0))" 2>/dev/null || echo "0")
  CYCLE_DIR=".research/cycles/cycle-$(printf '%03d' "$COMPLETED")"

  if [[ -d "$CYCLE_DIR" ]]; then
    # Read verdict to build commit message
    VERDICT_MSG="cycle-${COMPLETED}"
    if [[ -f "$CYCLE_DIR/verdict.json" ]]; then
      VERDICT_MSG=$(python3 -c "
import json
v = json.load(open('$CYCLE_DIR/verdict.json'))
status = 'ACCEPTED' if v.get('accepted') else 'REJECTED'
reason = v.get('reason', '')[:80]
print(f'research(cycle-${COMPLETED}): {status} — {reason}')
" 2>/dev/null || echo "research(cycle-${COMPLETED}): completed")
    fi

    # Stage everything: cycle artifacts, state, backlog, and any source changes
    git add -A
    if ! git diff --cached --quiet; then
      git commit -m "$VERDICT_MSG"
      echo "=== Committed: $VERDICT_MSG ==="
    else
      echo "=== Nothing to commit ==="
    fi
  fi

  echo "=== Cycle $COMPLETED complete (iteration $iterations) ==="
done
