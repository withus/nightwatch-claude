# Nightwatch

Automated memory consolidation for [Claude Code](https://docs.anthropic.com/en/docs/claude-code).

Nightwatch runs as a nightly cron job (or manually), scans all your projects with `.claude/` directories, and autonomously cleans up stale context files, misplaced backups, duplicates, and completed items. This keeps your Claude Code memory small and your context window free of outdated files.

## Why I built this

I use Claude Code across many projects, and each of them keeps its own memory in `.claude/`. Over time these folders filled up, and every new session loaded that material into the context window again:

- **Backup drift:** `*.backup_*` files accumulate in `context/` and `memory/` folders, bloating the context window when agents scan those directories
- **Stale files:** Old plans, audit reports, and analysis files from weeks ago linger in `context/`, consuming tokens on every session start
- **Completed items pile up:** Tasks marked "done" and bugs marked "fixed" stay in `current-task.md` and `bugs-open.md`, making these files grow indefinitely
- **Duplicate content:** The same information ends up in multiple files across projects

Cleaning this up by hand in every project was not practical, so I wrote Nightwatch to do it as an unattended Claude Code session every night. Because it changes memory files without anyone watching, it copies every file to a trash folder before touching it, and the dry-run mode shows the planned actions first.

## Features

- **Multi-agent architecture:** parallel read-only scanners per project, sequential controller for decisions
- **3-tier schedule:** daily (backups, stale files), weekly (cross-project duplicates), monthly (trash cleanup)
- **Learning memory:** `memory.md` stores rules from user feedback, preventing repeated mistakes
- **Full rollback:** every file is copied to `~/nightwatch/trash/` before any change, retained for 30 days
- **Dry-run mode:** always test first with `--dry-run` to see what would happen
- **Conservative by default:** when uncertain, Nightwatch marks files for review instead of deleting them
- **Structured logs:** every run produces a detailed Markdown log with project summaries, actions, and statistics

## Quick Install

```bash
git clone https://github.com/withus/nightwatch-claude.git
cd nightwatch-claude
./install.sh
```

The install script will:
1. Copy `nightwatch.md` to `~/.claude/commands/`
2. Set up `~/.claude/nightwatch/` with `run.sh` and `memory.md`
3. Create the trash directory at `~/nightwatch/trash/`
4. Optionally add a cron entry

## Prerequisites

- [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code) installed and authenticated
- `cron` (for automated nightly runs) or run manually
- Projects organized with `.claude/` directories (the standard Claude Code project structure)

## Usage

### Manual run (recommended first)

```bash
# Dry-run: see what Nightwatch would do, without changing anything
claude /nightwatch --dry-run

# Live run: analyze and execute cleanup actions
claude /nightwatch
```

### Automated via cron

After running `install.sh`, a cron entry like this is added:

```cron
7 3 * * * ~/.claude/nightwatch/run.sh
```

Runs at 3:07 AM daily. Adjust the time in your crontab (`crontab -e`).

## How It Works

```
run.sh (cron wrapper)
  |
  +-- claude -p "/nightwatch" (autonomous session)
       |
       +-- Phase 0: Load memory, determine active tiers
       +-- Phase 1: Spawn read-only agents per project (parallel)
       +-- Phase 2: Check global memory index consistency
       +-- Phase 3: Apply decision tree to all findings
       +-- Phase 4: Execute actions (move/archive/mark) with trash backup
       +-- Phase 5: Output structured log (captured by run.sh)
       +-- Phase 6: Trash cleanup (monthly only)
```

Each finding passes through a 7-step decision tree and 5 safety checks before any action is taken.

See [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md) for the full architecture explanation.

## Configuration

Key settings in `run.sh` (via environment variables):

| Variable | Default | Description |
|----------|---------|-------------|
| `NIGHTWATCH_PROJECTS_DIR` | `~/projects` | Where to scan for projects |
| `NIGHTWATCH_MAX_TURNS` | `50` | Max Claude agent turns per run |
| `NIGHTWATCH_MAX_BUDGET` | `5` | Cost cap in USD per run |

See [docs/CONFIGURATION.md](docs/CONFIGURATION.md) for all options.

## What Nightwatch Does (and Doesn't)

### Will do:
- Move misplaced backup files to `.claude/backups/`
- Archive stale task-specific context files (> 30 days old)
- Delete exact (100%) duplicate files
- Mark completed items in active task/bug lists
- Check memory index consistency
- Learn from your feedback

### Will NOT do:
- Touch `rules/`, `docs/`, `CLAUDE.md`, `hooks/`, `settings.json`
- Delete `current-task.md` or `bugs-open.md`
- Delete files younger than 3 days
- Modify files edited in the last 60 minutes
- Auto-merge partial duplicates
- Touch credentials or `.env` files

## Dry-Run First

**Always run `--dry-run` before your first live run.** This shows exactly what Nightwatch would do without changing any files. Review the output, then run live when you're comfortable.

## Known Limitations

- **Path protection in dontAsk mode:** Claude Code blocks writes to `~/.claude/` in unattended mode. Nightwatch works around this by outputting logs to stdout (captured by `run.sh`) and placing the trash directory outside `~/.claude/`.
- **Bash pattern syntax:** Tool patterns like `Bash(mkdir:*)` don't work in CLI `--allowedTools` arguments, only in `settings.json`. Nightwatch uses unrestricted `Bash` with safety enforced via boundaries and budget caps.
- **LLM overgeneralization:** If one tool fails, the agent may assume similar tools also fail. The command includes explicit tool availability reminders to counteract this.

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for solutions to common issues.

## Example Logs

- [Dry-run example](examples/dry-run-log.md): shows planned actions without execution
- [Live-run example](examples/live-run-log.md): shows executed actions with statistics

## Project Structure

```
~/.claude/
  commands/
    nightwatch.md          # The main command (Claude reads this)
  nightwatch/
    run.sh                 # Cron wrapper script
    memory.md              # Learning memory (grows over time)
    logs/
      2026-04-15.md        # Daily run logs
      2026-04-16-run2.md   # Multiple runs per day get numbered
      cron.log             # Cumulative cron execution log

~/nightwatch/
  trash/
    2026-04-15/
      my-webapp/           # Originals backed up before deletion
      api-backend/
```

## Cost

Typical costs per run:
- Dry-run (3 projects): $0.10 to $0.30
- Live run (3 projects): $0.15 to $0.50
- Live run (10 projects): $0.50 to $2.00

The default `--max-budget-usd 5` cap prevents surprise bills.

## License

[MIT](LICENSE)
