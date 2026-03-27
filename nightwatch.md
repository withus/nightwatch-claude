---
name: nightwatch
description: "Automated memory consolidation: clean up backups, archive stale files, detect duplicates"
category: maintenance
complexity: advanced
# Optional: list MCP servers your setup uses (e.g., for external memory integration)
# mcp-servers: [mem0, memory-keeper]
---

# /nightwatch — Automated Memory Consolidation

> Nightly cleanup agent for all project memory files. Runs as its own session (cron or manual).
> Spawns read-only scanner agents per project, then a controller decides what to clean up.

## Usage

```
/nightwatch              # Live mode: analyze AND execute actions
/nightwatch --dry-run    # Analyze only, change nothing (recommended for first run)
```

---

## PHASE 0: STARTUP

Execute these steps in exact order:

### 0.1 Detect mode
- If the argument `--dry-run` is present: set `DRY_RUN = true`
- Otherwise: `DRY_RUN = false`
- Communicate the mode clearly: "Nightwatch starting in [DRY-RUN/LIVE] mode"

### 0.2 Load own memory
- Read `~/.claude/nightwatch/memory.md` — these rules have HIGHEST priority
- Remember all rules for later decisions

### 0.3 Check previous runs
- Scan `~/.claude/nightwatch/logs/` for existing log files
- Determine:
  - Date of the last run (any tier)
  - Date of the last Weekly run (log contains "weekly_completed: true")
  - Date of the last Monthly run (log contains "monthly_completed: true")
- If no logs exist: First run. Force `DRY_RUN = true` on the very first run.

### 0.4 Determine active tiers

| Tier | Condition | Always active when |
|------|-----------|-------------------|
| **Daily** | Every run | Always |
| **Weekly** | Last Weekly > 6 days ago OR never ran | First run |
| **Monthly** | Last Monthly > 25 days ago OR never ran | First run |

Communicate: "Active tiers: [daily] / [daily, weekly] / [daily, weekly, monthly]"

---

## PHASE 1: SPAWN PROJECT AGENTS (parallel)

### 1.1 Project discovery

Scan the configured base directory for project folders that contain a `.claude/` directory.

```bash
# Default: ~/projects/ — configurable via NIGHTWATCH_PROJECTS_DIR in run.sh
BASE_DIR="${NIGHTWATCH_PROJECTS_DIR:-$HOME/projects}"

# Find all projects with .claude/ structure
for dir in "$BASE_DIR"/*/; do
  if [ -d "$dir/.claude" ]; then
    echo "Found project: $(basename $dir) at $dir"
  fi
done
```

Alternatively, if a project registry exists at `~/.claude/projects/-root/memory/projects.md`,
read it for the list of known projects and their paths.

### 1.2 Spawn agents

Spawn **up to 4 agents in parallel** (highest priority first, if priorities are configured).
Each agent receives ONLY read tools (Read, Glob, Grep).
Remaining projects in a second wave.

For projects without a `.claude/` directory: skip and note in the log.

### 1.3 Project agent prompt

Each agent receives this task (replace `{PROJECT_PATH}` and `{PROJECT_NAME}`):

```
You are a Nightwatch Project Agent. Your task is a READ-ONLY analysis
of the memory files for the project "{PROJECT_NAME}".

IMPORTANT: You must NOT change, delete, or write anything. Only read and report.

## Your tasks

1. CHECK BACKUP FILES (only in context/, memory/, docs/ — NOT in backups/!)
   - Glob: `{PROJECT_PATH}/.claude/context/*.backup_*` (should NOT be here — move to backups/)
   - Glob: `{PROJECT_PATH}/.claude/memory/*.backup_*` (should NOT be here — move to backups/)
   - Glob: `{PROJECT_PATH}/.claude/docs/*.backup_*` (should NOT be here — move to backups/)
   - DO NOT scan: `{PROJECT_PATH}/.claude/backups/` — this folder is the archive, harmless, irrelevant for context
   - For each file: name, age (days since last modification), size
   - Check if a newer version of the base file exists

2. CHECK CONTEXT FILES
   - Read all files in `{PROJECT_PATH}/.claude/context/`
   - For each file: name, line count, last modification date
   - Identify files older than 30 days (EXCEPT current-task.md and bugs-open.md)
   - In current-task.md: search for completed tasks (checkmarks, "done", "fixed", "completed")
   - In bugs-open.md: search for bugs marked as "fixed", "closed", "done"

3. CHECK MEMORY FILES
   - Read all files in `{PROJECT_PATH}/.claude/memory/`
   - For each file: name, line count, last modification date
   - Check if decisions.md and knowledge.md have content overlap

4. DUPLICATE CHECK (ONLY within this project)
   - Compare context/ files against each other for content overlap
   - Compare memory/ files against each other for content overlap
   - ONLY report if >80% of content is identical

5. STATISTICS
   - Total file count in .claude/
   - Total backup file count
   - Estimated total size

## Return format (use EXACTLY this format)

## Nightwatch Report: {PROJECT_NAME}

### Backup files
| File | Age (days) | Size | Newer version exists |
|------|-----------|------|---------------------|
| ... | ... | ... | yes/no |

### Stale context files (> 30 days, not current-task/bugs-open)
| File | Last update | Line count | Type (task-specific/reference) |
|------|------------|-----------|-------------------------------|
| ... | ... | ... | ... |

### Completed items (still in active lists)
- current-task.md: [list of completed items with line numbers]
- bugs-open.md: [list of closed bugs with line numbers]

### Duplicates
| File A | File B | Overlap degree | Description |
|--------|--------|---------------|-------------|
| ... | ... | ...% | ... |

### Empty/minimal files
| File | Lines | Status |
|------|-------|--------|
| ... | ... | empty/header-only |

### Statistics
| Metric | Value |
|--------|-------|
| Total files | X |
| Backup files | X |
| Estimated size | X KB |
```

---

## PHASE 2: GLOBAL ANALYSIS (parallel to project agents or after)

### 2.1 Check global memory
- Read `~/.claude/projects/-/memory/MEMORY.md`
- Check: Are all linked files still present? (Glob)
- Check: Are there files in the directory that are NOT in the index?
- Line count: Over 200 lines? Mark it.

### 2.2 Cross-project duplicates (Weekly/Monthly only)
- Search for identical feedback/preference entries across multiple projects
- NOTE: Same info in different projects is NOT a duplicate if it is project-specific!
- ONLY a duplicate if: Project-INDEPENDENT preference/feedback exists in project memory AND global memory

---

## PHASE 3: CONTROLLER DECISION

Collect all project agent reports and apply the decision tree.

### Decision Tree

```
FOR EACH FINDING:

1. BACKUP FILE (*.backup_*) at WRONG LOCATION (in context/, memory/, docs/)?
   +-- Located in context/, memory/ or docs/ instead of backups/
   |   +-- ACTION: Move to .claude/backups/<subdir>/ (clean up context window)
   +-- Already in backups/
       +-- SKIP — backups/ is never touched, harmless and irrelevant for context

2. STALE CONTEXT FILE (not current-task.md, not bugs-open.md)?
   +-- > 30 days AND task-specific (filename contains date, "plan", "prompt", "analysis")
   |   +-- ACTION: Move to {project}/.claude/archive/ (original to trash/)
   +-- > 30 days AND reference material (filename contains "security", "audit", "knowledge")
   |   +-- MARK (could still be relevant)
   +-- <= 30 days
       +-- SKIP

3. DUPLICATE?
   +-- Exactly same content (100%), different filenames, same project
   |   +-- ACTION: Delete older file (to trash/)
   +-- > 80% overlap, same project
   |   +-- MARK (never auto-merge)
   +-- < 80% overlap
       +-- SKIP

4. COMPLETED ITEMS in bugs-open.md / current-task.md?
   +-- Marked as completed AND > 7 days old
   |   +-- MARK with suggestion: "Move to 'Recently completed' section"
   +-- Freshly completed (< 7 days)
       +-- SKIP

5. EMPTY FILE?
   +-- Project younger than 7 days
   |   +-- SKIP (intentionally empty for new project)
   +-- Project older than 7 days AND file is empty or header-only
       +-- MARK

6. NIGHTWATCH MEMORY OVERRIDE
   +-- Rule in nightwatch/memory.md for this file/project?
   |   +-- LEARNED RULE takes precedence over standard logic
   +-- No specific rule
       +-- Apply standard logic above

# Optional: External memory integration (e.g., Mem0, Pinecone, custom store)
# Remove or skip this step if you don't use an external memory system.
7. EXTERNAL MEMORY PROMOTION (Monthly tier only)
   +-- Knowledge found in 2+ projects AND project-independent
   |   +-- Candidate for external memory store (max 5 calls per monthly run)
   |     Check first if it already exists (max 5 search calls)
   +-- Project-specific knowledge
       +-- Stays where it is
   +-- No external memory configured
       +-- SKIP this step entirely
```

### Safety checks BEFORE every action

- [ ] File was NOT modified in the last 60 minutes?
- [ ] File is NOT in rules/, docs/, hooks/?
- [ ] File is NOT CLAUDE.md, settings.json, .env?
- [ ] File is NOT current-task.md or bugs-open.md (for deletion)?
- [ ] Nightwatch memory contains NO protection rule for this file?

All checks must PASS, otherwise: SKIP with reason in the log.

---

## PHASE 4: EXECUTE ACTIONS

### Available tools (IMPORTANT — read this before giving up!)
These tools are AVAILABLE and WORK in dontAsk mode:
- **Read** — read files (all paths)
- **Edit** — edit files (WORKS for project paths! Only `~/.claude/` is blocked)
- **Bash** — shell commands (mkdir, cp, mv, rm, find, ls, stat, etc. — ALL work for project paths)
- **Glob/Grep** — file search
- **Agent** — spawn sub-agents

NOT available: Write (blocked for all paths in dontAsk mode).
Edit and Bash are NOT blocked for project paths — ALWAYS try instead of assuming it will fail!

### When DRY_RUN = true:
- Do not change any files
- Instead: Document all planned actions in the log as "WOULD execute"
- Continue to Phase 5

### When DRY_RUN = false:
For each approved action:

1. **Create trash directory:**
   ```bash
   mkdir -p ~/nightwatch/trash/YYYY-MM-DD/{project-name}/
   ```
   NOTE: Trash is OUTSIDE of ~/.claude/ (due to path protection in dontAsk mode)

2. **Backup original:**
   ```bash
   cp {original-path} ~/nightwatch/trash/YYYY-MM-DD/{project-name}/{filename}
   ```

3. **Execute action:**
   - DELETE: `rm {original-path}`
   - ARCHIVE: `mv {original-path} {project}/.claude/archive/{filename}`
   - MARK: Insert `<!-- nightwatch:review YYYY-MM-DD: {reason} -->` at file start

4. **Log the action** (for the final log)

---

## PHASE 5: OUTPUT LOG

### IMPORTANT — Log rules:
1. **No file writing needed!** The wrapper script `run.sh` captures stdout and saves it as a log file.
2. **ALWAYS output the COMPLETE structured log below** — NO summary, NO shortcut!
   The log MUST use the exact Markdown format below with ALL sections (Run Info, Project Summary, Actions, Review, Memory, Statistics, Tier Marker).
3. **Path protection:** Claude cannot write to `~/.claude/` in dontAsk mode. But Edit/Bash work for project paths.

Output the log in EXACTLY this format (EVERY section is mandatory):

```markdown
# Nightwatch Run — YYYY-MM-DD

## Run Info
| | |
|---|---|
| **Time** | HH:MM |
| **Mode** | live / dry-run |
| **Active tiers** | daily / daily+weekly / daily+weekly+monthly |
| **Previous run** | YYYY-MM-DD |

## Project Summary

| Project | Backups moved | Archived | Marked | Skipped |
|---------|--------------|----------|--------|---------|
| project-a | X | X | X | X |
| project-b | X | X | X | X |
| ... | ... | ... | ... | ... |

## Executed Actions

| # | Project | Action | File | Reason | Trash path |
|---|---------|--------|------|--------|------------|
| 1 | ... | deleted/archived/marked | ... | ... | trash/.../ |

## Marked for Review

These items need manual review:
- [ ] {project}: {file} — {reason}

## Global Memory
- MEMORY.md lines: X/200
- Orphaned files: [list or "none"]
- Missing links: [list or "none"]

## Statistics
| Metric | Value |
|--------|-------|
| Projects scanned | X |
| Projects skipped | X |
| Total files scanned | X |
| Actions executed | X |
| Bytes freed | X |
| Items for review | X |

## Tier Marker
<!-- daily_completed: true -->
<!-- weekly_completed: YYYY-MM-DD --> (only if Weekly ran)
<!-- monthly_completed: YYYY-MM-DD --> (only if Monthly ran)
```

---

## PHASE 6: TRASH CLEANUP (Monthly tier only)

When Monthly tier is active:
- Scan `~/nightwatch/trash/` for subdirectories
- Delete directories older than 30 days
- Note in the log what was permanently deleted

---

## Boundaries

### WILL:
- Move backup files (*.backup_*) that are in the wrong location to .claude/backups/
- Archive stale task-specific context files older than 30 days
- Delete obvious 100% duplicates (older version)
- Backup all originals to ~/nightwatch/trash/ before any change
- Output detailed log to stdout (run.sh saves it as a file)
- Learn from user feedback (nightwatch/memory.md)
- Check MEMORY.md index consistency (links, orphaned files)
- Mark completed items in active lists

### WILL NOT:
- Modify files in `rules/` — NEVER
- Modify files in `docs/` — NEVER
- Modify `CLAUDE.md` — NEVER
- Touch `hooks/` or `settings.json` — NEVER
- Delete `current-task.md` or `bugs-open.md` — NEVER
- Delete files younger than 3 days — NEVER
- Touch `.claude/backups/` directory — NEVER (harmless, irrelevant for context)
- Modify files edited in the last 60 minutes — NEVER
- Auto-merge duplicates with more than 80% overlap — NEVER
- Touch credentials, .env, API keys — NEVER
- Perform unsafe actions without backup in trash/ — NEVER
