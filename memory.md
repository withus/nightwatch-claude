# Nightwatch Memory

Learned rules from user feedback. Each entry is a permanent instruction.
Nightwatch reads this file on every run and applies all rules.

---

## General Rules

- Conservative: When uncertain, MARK (`<!-- nightwatch:review -->`) instead of delete
- Always backup originals to `~/nightwatch/trash/YYYY-MM-DD/` before any deletion
- Never touch `rules/`, `docs/`, or `CLAUDE.md`
- Never touch `hooks/` or `settings.json`
- Files modified in the last 60 minutes: SKIP
- Backup files (*.backup_*) NEVER delete — only move if in the wrong location (to .claude/backups/)
- `.claude/backups/` directory NEVER touch — harmless, versioned, irrelevant for context
- `current-task.md` and `bugs-open.md` never delete or archive
- For partial overlap (< 80%): Only mark, never auto-merge
- If Markdown version has MORE detail than external memory version: keep Markdown (not a duplicate)

## Backup Convention

- Backups for .claude/ files belong in `.claude/backups/{context,memory,docs}/`, NOT next to originals
- When scanning for backups: check both `.claude/backups/` and (legacy) the original folders
- Old backups still next to originals: move to `.claude/backups/`

## Path Protection Rule

- Claude cannot write to `~/.claude/` in `dontAsk` mode (built-in path protection)
- Log output: ONLY to stdout — `run.sh` saves the output as a dated log file
- Trash directory: `~/nightwatch/trash/` (NOT `~/.claude/nightwatch/trash/`)
- Project paths (e.g. `~/projects/.../.claude/`) are NOT affected — Bash operations work there

## CLI allowedTools Syntax

- Bash patterns like `Bash(mkdir:*)` only work in settings.json, NOT in the --allowedTools CLI argument
- In CLI: use only `Bash` without pattern (allows all shell commands)
- Security via: nightwatch.md boundaries + max-turns + max-budget

## Project-specific Rules

(populated through user feedback — add rules here as you learn them)

## Errors That Must Not Be Repeated

(populated automatically — each entry documents a failure and its fix)

---

*Created: (auto-populated on first run)*
*Last updated: (auto-populated on first run)*
