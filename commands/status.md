---
description: "Show current research team state, progress, and backlog"
allowed-tools: [Read, Grep, Glob]
---

Read and report the current state of the research team.

1. Read `.research/state.json`. If it does not exist, report: "No research state found. Run `/research-team:run` to start the first cycle."

2. If state exists, print:
   ```
   === Research Team Status ===
   Current cycle: {current_cycle}
   Phase: {current_phase}
   Last completed: cycle-{last_completed_cycle} at {last_completed_at}
   Cumulative score: {cumulative_score}
   Accepted: {total_accepted} | Rejected: {total_rejected}
   Active focus: {active_focus or "none"}
   ```

3. If `current_phase` is `"failed"`, also print the error details from `state.json.error`.

4. Read `.research/backlog.json` and print:
   ```
   === Backlog ({pending_count} pending) ===
   ```
   Then list each pending item with: priority, title, source, and whether it was previously attempted.

5. If the last completed cycle exists, read its `verdict.json` and print:
   ```
   === Last Cycle Verdict ===
   Cycle {N}: {ACCEPTED/REJECTED} — {reason}
   Score delta: {score_delta}
   ```

6. If the last completed cycle has a `review.md`, extract and print the "Future Work" section.
