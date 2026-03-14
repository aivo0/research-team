# research-team — Autonomous research plugin for Claude Code

A Claude Code plugin that systematically finds, implements, verifies, and documents code improvements. It orchestrates four specialized agents through a structured cycle — each improvement is backed by evidence, empirically tested, and documented before acceptance.

## How it works

```
Your codebase
      │
      ▼
┌─────────────┐
│   Scout     │  literature-scout agent
│             │  Researches state-of-the-art techniques,
│             │  produces ranked recommendations
└──────┬──────┘
       │  scout-report.md
       ▼
┌─────────────┐
│  Implement  │  implementer agent
│             │  Minimal, targeted code changes
│             │  with plan-before-code discipline
└──────┬──────┘
       │  implementation-diff.patch
       ▼
┌─────────────┐
│   Verify    │  ablation-verifier agent
│             │  Benchmarks, ablation studies,
│             │  quantitative before/after metrics
└──────┬──────┘
       │  ablation-report.md
       ▼
┌─────────────┐
│   Review    │  reviewer-documenter agent
│             │  Evidence-based ACCEPT/REJECT,
│             │  backlog maintenance, documentation
└──────┬──────┘
       │  verdict.json
       ▼
  Next cycle
```

Every decision is traced: scout findings, implementation diffs, benchmark results, and review verdicts are stored in `.research/cycles/cycle-NNN/`.

## Installation

Requires [Claude Code](https://docs.anthropic.com/en/docs/claude-code) CLI.

### Quick start (per-session)

```bash
git clone https://github.com/aivo0/research-team.git
claude --plugin-dir ./research-team
```

This loads the plugin for that session only. Use `/reload-plugins` inside the session to pick up changes without restarting.

### Persistent install (local marketplace)

Register the plugin so it loads automatically in every session:

```bash
git clone https://github.com/aivo0/research-team.git

# 1. Symlink into local marketplace
mkdir -p ~/.claude/plugins/local/plugins
ln -s "$(pwd)/research-team" ~/.claude/plugins/local/plugins/research-team

# 2. Add to marketplace manifest (~/.claude/plugins/local/.claude-plugin/marketplace.json)
#    Append to the "plugins" array:
```

```json
{
  "name": "research-team",
  "description": "Autonomous research team for evidence-backed code improvements",
  "version": "0.1.0",
  "author": { "name": "Aivo Olev" },
  "source": "./plugins/research-team",
  "category": "development"
}
```

```bash
# 3. Enable in ~/.claude/settings.json — add to "enabledPlugins":
#    "research-team@local": true

# 4. Copy plugin files to cache
mkdir -p ~/.claude/plugins/cache/local/research-team/0.1.0
cp -r research-team/.claude-plugin research-team/agents research-team/commands \
  research-team/scripts ~/.claude/plugins/cache/local/research-team/0.1.0/
```

Restart Claude Code. The agents should appear under Plugin agents in `/agents`.

## Usage

### Run a cycle

```
/research-team:run
/research-team:run context handling pipeline
```

Runs one complete Scout → Implement → Verify → Review cycle. An optional argument sets the focus area; otherwise the plugin picks one from the backlog or analyzes the codebase.

### Check status

```
/research-team:status
```

Shows current cycle number, cumulative improvement score, acceptance/rejection counts, active focus area, and backlog.

### Resume a failed cycle

```
/research-team:resume
```

Recovers from a failed or interrupted cycle — retries the failed phase or resumes from the last checkpoint.

### Natural language

The agents also activate automatically when Claude Code determines the task matches:

```
Find state-of-the-art improvements for the parsing pipeline
```

```
Verify the semantic chunking improvement with ablation studies
```

### Continuous loop

Run multiple cycles unattended using the shell script:

```bash
bash scripts/research-loop.sh
bash scripts/research-loop.sh --max-cycles 5
bash scripts/research-loop.sh --focus "error handling"
```

Each cycle launches a fresh Claude Code session (`claude -p`) for clean context. Results are auto-committed to git with the verdict in the commit message. The loop stops on failure — use `/research-team:resume` to investigate.

### Validate state

```bash
bash scripts/validate-state.sh
bash scripts/validate-state.sh .research
```

Checks `.research/` directory integrity: valid JSON in state and backlog files, consistent cycle numbering, and expected artifacts per cycle.

## State management

The plugin maintains its state in a `.research/` directory at the project root:

| File | Purpose |
|---|---|
| `state.json` | Current cycle, phase, cumulative score, error info |
| `backlog.json` | Improvement queue with priorities and status |
| `cycles/cycle-NNN/` | Per-cycle artifacts (scout report, diff, metrics, verdict) |

## Project structure

```
research-team/
├── .claude-plugin/
│   └── plugin.json          # Plugin manifest
├── agents/
│   ├── literature-scout.md  # Phase 1: research improvements
│   ├── implementer.md       # Phase 2: targeted code changes
│   ├── ablation-verifier.md # Phase 3: empirical verification
│   └── reviewer-documenter.md # Phase 4: review & document
├── commands/
│   ├── run.md               # /research-team:run — one full cycle
│   ├── status.md            # /research-team:status — state report
│   └── resume.md            # /research-team:resume — recover failures
└── scripts/
    ├── research-loop.sh     # Continuous cycle runner
    └── validate-state.sh    # State integrity checker
```

## License

MIT
