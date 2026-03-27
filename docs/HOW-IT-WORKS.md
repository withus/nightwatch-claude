# How It Works

Nightwatch is a multi-agent memory consolidation system for Claude Code. It runs autonomously (via cron or manually) and cleans up the `.claude/` directories across all your projects.

## Architecture Overview

```
run.sh (Bash wrapper)
  |
  +-- claude -p "/nightwatch" (starts Claude session)
       |
       +-- Phase 0: Startup (load memory, determine tiers)
       |
       +-- Phase 1: Spawn project agents (parallel, read-only)
       |     +-- Agent: project-a (Read, Glob, Grep only)
       |     +-- Agent: project-b
       |     +-- Agent: project-c
       |     +-- Agent: project-d
       |
       +-- Phase 2: Global analysis (MEMORY.md consistency)
       |
       +-- Phase 3: Controller decision (apply decision tree)
       |
       +-- Phase 4: Execute actions (move, archive, mark)
       |
       +-- Phase 5: Output structured log (captured by run.sh)
       |
       +-- Phase 6: Trash cleanup (monthly only)
```

## The 6 Phases

### Phase 0: Startup

Nightwatch loads its own memory file (`~/.claude/nightwatch/memory.md`) which contains learned rules from previous runs and user feedback. These rules have the highest priority — they override the default decision tree.

It then checks previous run logs to determine which maintenance tiers should be active:

- **Daily:** Runs every time. Checks backups, stale files, duplicates.
- **Weekly:** Runs if last weekly was > 6 days ago. Adds cross-project duplicate detection.
- **Monthly:** Runs if last monthly was > 25 days ago. Adds trash cleanup and external memory promotion.

### Phase 1: Project Scanning

Up to 4 read-only agents are spawned in parallel. Each agent scans one project's `.claude/` directory and returns a structured report covering:

- **Misplaced backups:** `*.backup_*` files in `context/`, `memory/`, or `docs/` (should be in `backups/`)
- **Stale files:** Context files older than 30 days
- **Completed items:** Tasks/bugs marked as done but still in active lists
- **Duplicates:** Files with >80% content overlap within the same project
- **Empty files:** Files that are empty or contain only headers

The agents have ONLY read access (Read, Glob, Grep). They cannot modify anything.

### Phase 2: Global Analysis

While project agents run (or after), Nightwatch checks the global memory index (`~/.claude/projects/-/memory/MEMORY.md`):

- Are all linked files still present?
- Are there files in the directory not listed in the index?
- Is the index approaching the 200-line limit?

On weekly/monthly runs, it also looks for cross-project duplicates (project-independent knowledge duplicated across multiple project memories).

### Phase 3: Controller Decision

All agent reports are collected and each finding is passed through a 7-step decision tree:

1. **Misplaced backup?** → Move to `.claude/backups/`
2. **Stale context file?** → Archive (task-specific) or Mark (reference material)
3. **Duplicate?** → Delete exact match / Mark partial overlap
4. **Completed items?** → Mark for review (if > 7 days old)
5. **Empty file?** → Mark (unless project is new)
6. **Memory override?** → Apply learned rule instead of default
7. **Cross-project knowledge?** → Candidate for external memory (monthly only)

Every action passes 5 safety checks before execution:
- Not modified in last 60 minutes
- Not in protected directories (rules/, docs/, hooks/)
- Not a protected file (CLAUDE.md, settings.json, .env)
- Not current-task.md or bugs-open.md (for deletion)
- No memory override blocking it

### Phase 4: Action Execution

In **dry-run mode**, all actions are logged as "WOULD execute" without any changes.

In **live mode**, every action follows this sequence:
1. Create trash directory: `~/nightwatch/trash/YYYY-MM-DD/{project}/`
2. Copy original to trash (rollback safety net)
3. Execute the action (delete, archive, or mark)
4. Log the action

### Phase 5: Log Output

The structured Markdown log is output to stdout. The wrapper script `run.sh` captures it and saves it as a dated file in `~/.claude/nightwatch/logs/`.

This stdout-based approach works around Claude Code's path protection for `~/.claude/` in dontAsk mode — Claude cannot write files there directly, but `run.sh` can.

### Phase 6: Trash Cleanup

On monthly runs, the trash directory (`~/nightwatch/trash/`) is scanned. Subdirectories older than 30 days are permanently deleted. This prevents unbounded trash growth while keeping a 30-day rollback window.

## Key Design Principles

| Principle | Implementation |
|-----------|---------------|
| **Conservative** | When uncertain, MARK instead of delete |
| **Rollback** | All originals saved to trash/ before any change |
| **Learning** | memory.md stores rules permanently, updated by user feedback |
| **Multi-agent** | Parallel read-only scanners, sequential controller |
| **Tiered schedule** | Daily/Weekly/Monthly with automatic detection |
| **Clear boundaries** | Explicit WILL and WILL NOT lists |

## Security Model

Nightwatch runs with `--permission-mode dontAsk`, meaning it auto-approves only the explicitly listed tools. Combined with:

- **`--max-turns 50`**: Limits total agent turns (prevents runaway loops)
- **`--max-budget-usd 5`**: Hard cost cap for unattended execution
- **Boundaries in nightwatch.md**: Explicit lists of what Nightwatch will and will not do
- **Safety checks**: 5-point checklist before every destructive action
- **Trash backups**: Every deleted/moved file is preserved for 30 days
