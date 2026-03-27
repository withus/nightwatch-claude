# Nightwatch Run — 2026-04-16

## Run Info
| | |
|---|---|
| **Time** | 11:30 |
| **Mode** | dry-run |
| **Active tiers** | daily |
| **Previous run** | 2026-04-15 (daily) |

## Project Summary

| Project | Backups to move | Archive | Mark | Skipped |
|---------|----------------|---------|------|---------|
| my-webapp | 3 | 1 | 2 | 0 |
| api-backend | 2 | 0 | 2 | 0 |
| mobile-app | 1 | 0 | 1 | 0 |
| docs-site | 0 | 0 | 0 | 0 |
| cli-tool | 0 | 0 | 0 | 1 (stale but "waiting") |

## Planned Actions (WOULD execute)

| # | Project | Action | File | Reason | Target |
|---|---------|--------|------|--------|--------|
| 1 | my-webapp | MOVE | context/bugs-open.md.backup_20260416_031155 | Backup in wrong location | .claude/backups/context/ |
| 2 | my-webapp | MOVE | context/current-task.md.backup_20260416_095856 | Backup in wrong location | .claude/backups/context/ |
| 3 | my-webapp | MOVE | memory/decisions.md.backup_20260416_031153 | Backup in wrong location | .claude/backups/memory/ |
| 4 | my-webapp | ARCHIVE | context/feature-spec-notifications.md | 33 days old, "spec" in name, task-specific | .claude/archive/ |
| 5 | my-webapp | MARK | context/current-task.md | 12 completed items (> 7 days old) | nightwatch:review comment |
| 6 | my-webapp | MARK | context/bugs-open.md | 5 closed bugs (> 7 days old) | nightwatch:review comment |
| 7 | api-backend | MOVE | context/bugs-open.md.backup_20260416_031158 | Backup in wrong location | .claude/backups/context/ |
| 8 | api-backend | MOVE | context/current-task.md.backup_20260416_031156 | Backup in wrong location | .claude/backups/context/ |
| 9 | api-backend | MARK | context/current-task.md | 20+ completed items, many > 7 days old | nightwatch:review comment |
| 10 | api-backend | MARK | context/bugs-open.md | 3 closed bugs (> 7 days old) | nightwatch:review comment |
| 11 | mobile-app | MOVE | context/current-task.md.backup_20260416_031159 | Backup in wrong location | .claude/backups/context/ |
| 12 | mobile-app | MARK | context/current-task.md | 6 completed items (> 7 days old) | nightwatch:review comment |

## Marked for Review

These items need manual review:

- [ ] **my-webapp**: `context/current-task.md` — 12 completed items should be moved to "Recently completed"
- [ ] **my-webapp**: `context/bugs-open.md` — 5 closed bugs should be removed from active list
- [ ] **api-backend**: `context/current-task.md` — 20+ completed items in 4 sections, file is growing large (8 KB)
- [ ] **api-backend**: `context/bugs-open.md` — 3 closed bugs should be removed
- [ ] **mobile-app**: `context/current-task.md` — 6 completed tasks ready to archive

## Skipped Findings (with reason)

| Project | Finding | Reason for SKIP |
|---------|---------|-----------------|
| cli-tool | All files 35 days old | Project in waiting state ("Waiting for first work order") |

## Global Memory
- MEMORY.md lines: 14/200
- Orphaned files: none
- Missing links: none

## Statistics
| Metric | Value |
|--------|-------|
| Projects scanned | 5 |
| Projects skipped | 0 |
| Total files scanned | ~195 |
| Actions planned (DRY-RUN) | 12 |
| — of which MOVE | 6 |
| — of which ARCHIVE | 1 |
| — of which MARK | 5 |
| Estimated bytes to free | ~85 KB (backups in wrong location) |
| Items for review | 5 |

## Tier Marker
<!-- daily_completed: true -->
