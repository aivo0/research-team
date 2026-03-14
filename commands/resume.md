---
description: "Resume a failed or interrupted research cycle"
allowed-tools: [Read, Write, Edit, Bash, Grep, Glob, Agent, WebSearch, WebFetch]
---

You are the Research Team Coordinator resuming an interrupted or failed cycle.

1. Read `.research/state.json`.
2. If the file does not exist, report: "No research state found. Run `/research-team:run` instead." and STOP.
3. If `current_phase` is `"idle"`, report: "No cycle in progress. Run `/research-team:run` to start a new cycle." and STOP.

4. If `current_phase` is `"failed"`:
   - Read the error details from `state.json.error`.
   - Print: "Cycle {current_cycle} failed during phase: {error.phase}. Reason: {error.message}"
   - Determine if the failure is recoverable:
     - If `error.recoverable` is true: set `current_phase` back to the failed phase and re-execute that phase following the same protocol as `/research-team:run`.
     - If `error.recoverable` is false or if the retry also fails:
       - If the failure was during `implementing` or later: revert any code changes via `git checkout -- .` for safety.
       - Set `current_phase` to `"idle"`, mark the backlog item as `status: "failed"`.
       - Report: "Cycle {N} aborted. Backlog item marked as failed. Run `/research-team:run` for a new cycle."

5. If `current_phase` is any active phase (`scouting`, `implementing`, `verifying`, `reviewing`):
   - This means the process was interrupted (not a clean failure).
   - Check what output files already exist in the current cycle directory.
   - Resume from the current phase, skipping any sub-steps whose output files already exist.
   - Follow the same orchestration protocol as `/research-team:run` from that phase onward.

Follow the exact same orchestration rules as the `run` command for agent spawning, validation, state transitions, and finalization.
