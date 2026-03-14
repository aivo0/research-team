#!/usr/bin/env bash
# Validate .research/ directory integrity
set -euo pipefail

RESEARCH_DIR="${1:-.research}"

errors=0

# Check directory exists
if [ ! -d "$RESEARCH_DIR" ]; then
  echo "ERROR: $RESEARCH_DIR directory not found"
  exit 1
fi

# Check state.json
if [ ! -f "$RESEARCH_DIR/state.json" ]; then
  echo "ERROR: state.json not found"
  errors=$((errors + 1))
else
  if ! python3 -c "import json; json.load(open('$RESEARCH_DIR/state.json'))" 2>/dev/null; then
    echo "ERROR: state.json is not valid JSON"
    errors=$((errors + 1))
  else
    echo "OK: state.json is valid"
    phase=$(python3 -c "import json; print(json.load(open('$RESEARCH_DIR/state.json'))['current_phase'])")
    cycle=$(python3 -c "import json; print(json.load(open('$RESEARCH_DIR/state.json'))['current_cycle'])")
    echo "  Phase: $phase | Cycle: $cycle"
  fi
fi

# Check backlog.json
if [ ! -f "$RESEARCH_DIR/backlog.json" ]; then
  echo "ERROR: backlog.json not found"
  errors=$((errors + 1))
else
  if ! python3 -c "import json; json.load(open('$RESEARCH_DIR/backlog.json'))" 2>/dev/null; then
    echo "ERROR: backlog.json is not valid JSON"
    errors=$((errors + 1))
  else
    count=$(python3 -c "import json; print(len(json.load(open('$RESEARCH_DIR/backlog.json'))['items']))")
    echo "OK: backlog.json is valid ($count items)"
  fi
fi

# Check cycles directory
if [ -d "$RESEARCH_DIR/cycles" ]; then
  cycle_count=0
  for cycle_dir in "$RESEARCH_DIR/cycles"/cycle-*/; do
    [ -d "$cycle_dir" ] || continue
    cycle_count=$((cycle_count + 1))
    cycle_name=$(basename "$cycle_dir")

    # Check expected files
    has_scout=false
    has_plan=false
    has_verdict=false

    [ -f "$cycle_dir/scout-report.md" ] && has_scout=true
    [ -f "$cycle_dir/implementation-plan.md" ] && has_plan=true
    [ -f "$cycle_dir/verdict.json" ] && has_verdict=true

    if [ "$has_verdict" = true ]; then
      accepted=$(python3 -c "import json; print(json.load(open('${cycle_dir}verdict.json'))['accepted'])" 2>/dev/null || echo "PARSE_ERROR")
      echo "OK: $cycle_name — verdict: $accepted"
    elif [ "$has_plan" = true ]; then
      echo "WARN: $cycle_name — has implementation plan but no verdict (incomplete cycle?)"
    elif [ "$has_scout" = true ]; then
      echo "WARN: $cycle_name — has scout report only (interrupted early?)"
    else
      echo "WARN: $cycle_name — empty cycle directory"
    fi
  done
  echo "Total cycles: $cycle_count"
else
  echo "INFO: No cycles directory yet"
fi

if [ $errors -gt 0 ]; then
  echo ""
  echo "VALIDATION FAILED: $errors error(s) found"
  exit 1
else
  echo ""
  echo "VALIDATION PASSED"
  exit 0
fi
