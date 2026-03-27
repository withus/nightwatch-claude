# Configuration

Nightwatch is designed to work out of the box with sensible defaults. Here's what you can customize.

## Environment Variables

Set these in your shell profile, crontab, or directly in `run.sh`:

| Variable | Default | Description |
|----------|---------|-------------|
| `NIGHTWATCH_DIR` | `~/.claude/nightwatch` | Base directory for Nightwatch files |
| `NIGHTWATCH_LOCKFILE` | `/tmp/nightwatch.lock` | Lock file to prevent concurrent runs |
| `NIGHTWATCH_LOGDIR` | `$NIGHTWATCH_DIR/logs` | Where run logs are stored |
| `NIGHTWATCH_MAX_TURNS` | `50` | Max Claude agent turns per run |
| `NIGHTWATCH_MAX_BUDGET` | `5` | Max cost in USD per run |
| `NIGHTWATCH_PROJECTS_DIR` | `~/projects` | Base directory to scan for projects |

## Project Discovery

By default, Nightwatch scans all subdirectories of `NIGHTWATCH_PROJECTS_DIR` for folders containing a `.claude/` directory. You have two options:

### Option A: Automatic discovery (default)

Any directory under your projects base path that contains `.claude/` will be scanned:

```
~/projects/
  my-webapp/.claude/       # -> scanned
  api-backend/.claude/     # -> scanned
  random-scripts/          # -> skipped (no .claude/)
```

### Option B: Project registry

If you maintain a project registry at `~/.claude/projects/-root/memory/projects.md`, Nightwatch will read it for project paths. This is useful if your projects are spread across multiple directories.

Example registry format:

```markdown
# Project Registry

| Project | Path | Priority |
|---------|------|----------|
| my-webapp | ~/projects/my-webapp/ | High |
| api-backend | ~/projects/api-backend/ | Medium |
| mobile-app | ~/work/mobile-app/ | Low |
```

## Cron Schedule

The default cron entry runs at 3:07 AM daily:

```cron
7 3 * * * ~/.claude/nightwatch/run.sh
```

Adjust the time to suit your workflow. Considerations:
- Run when you're not actively using Claude Code (to avoid conflicts with active sessions)
- Run after midnight so the date in logs reflects a new day
- The odd minute (`:07`) avoids collision with other cron jobs that run at `:00`

## Tier Schedule

The three tiers activate automatically based on the last run dates found in the log directory:

| Tier | Activates when | What it adds |
|------|---------------|-------------|
| **Daily** | Every run | Backup cleanup, stale file detection, duplicate check |
| **Weekly** | > 6 days since last weekly | Cross-project duplicate detection |
| **Monthly** | > 25 days since last monthly | Trash cleanup (delete > 30 days old), external memory promotion |

You don't need to configure these — they're determined automatically from the log history.

## Decision Tree Thresholds

These values are hardcoded in `nightwatch.md` but can be adjusted:

| Parameter | Default | Description |
|-----------|---------|-------------|
| Stale file age | 30 days | Context files older than this are candidates for archival |
| Completed item age | 7 days | Completed tasks/bugs older than this are marked for review |
| Duplicate threshold | 80% | Content overlap above this triggers a duplicate finding |
| Recent file protection | 60 minutes | Files modified within this window are never touched |
| Young file protection | 3 days | Files younger than this are never deleted |
| Trash retention | 30 days | How long trash is kept before permanent deletion |

## Memory Rules

`~/.claude/nightwatch/memory.md` is the learning brain of Nightwatch. It starts with general rules and grows over time:

- **General rules:** Conservative defaults (mark before delete, always backup, etc.)
- **Project-specific rules:** Added when you tell Nightwatch to treat a specific project differently
- **Error rules:** Added automatically when a run encounters a problem, preventing the same mistake

### Adding custom rules

You can edit `memory.md` directly. Example project-specific rules:

```markdown
## Project-specific Rules

- project "legacy-api": NEVER archive files in context/ — all are still referenced weekly
- project "docs-site": Skip entirely — managed by a different automation
- File "migration-plan.md" in any project: NEVER archive, always current
```

## Customizing the Command

The main logic lives in `nightwatch.md`. Key sections you might want to customize:

- **Phase 1.3 (Agent prompt):** Adjust what the scanner agents look for
- **Phase 3 (Decision tree):** Change rules for what triggers each action type
- **Boundaries (WILL/WILL NOT):** Add your own restrictions

## Cost Management

Nightwatch uses `--max-budget-usd 5` by default. Typical costs:

| Run type | Approximate cost |
|----------|-----------------|
| Dry-run, 3 projects | $0.10 - $0.30 |
| Live run, 3 projects | $0.15 - $0.50 |
| Live run, 10 projects | $0.50 - $2.00 |
| Monthly tier (with cross-project analysis) | $1.00 - $3.00 |

Costs depend on project size and number of findings. The budget cap ensures no surprise bills.
