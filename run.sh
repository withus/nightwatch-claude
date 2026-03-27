#!/bin/bash
# Nightwatch — Automated Memory Consolidation for Claude Code
# Runs via cron (default: 3:07 AM) or manually
# Starts a dedicated Claude session with the /nightwatch command
#
# IMPORTANT: Claude cannot write to ~/.claude/ in dontAsk mode
# (built-in path protection). This script handles:
# - Creating log files (LOGDIR)
# - Capturing Claude output into dated log file + cron.log

set -euo pipefail

# ── Configuration ──────────────────────────────────────────────
# Override these via environment variables or edit directly

NIGHTWATCH_DIR="${NIGHTWATCH_DIR:-$HOME/.claude/nightwatch}"
LOCKFILE="${NIGHTWATCH_LOCKFILE:-/tmp/nightwatch.lock}"
LOGDIR="${NIGHTWATCH_LOGDIR:-$NIGHTWATCH_DIR/logs}"
CRONLOG="$LOGDIR/cron.log"
DATE=$(date +%Y-%m-%d)
RUNLOG="$LOGDIR/${DATE}.md"

# Claude CLI options
MAX_TURNS="${NIGHTWATCH_MAX_TURNS:-50}"
MAX_BUDGET="${NIGHTWATCH_MAX_BUDGET:-5}"

# ── Setup ──────────────────────────────────────────────────────

# Ensure log directory exists
mkdir -p "$LOGDIR"

# Prevent concurrent runs
if [ -f "$LOCKFILE" ]; then
    PID=$(cat "$LOCKFILE" 2>/dev/null)
    if kill -0 "$PID" 2>/dev/null; then
        echo "$(date '+%Y-%m-%d %H:%M:%S') — Nightwatch already running (PID $PID), skipping." >> "$CRONLOG"
        exit 0
    fi
    # Remove stale lockfile
    rm -f "$LOCKFILE"
fi

# Set lockfile
echo $$ > "$LOCKFILE"
trap 'rm -f "$LOCKFILE"' EXIT

# Cron log header
echo "" >> "$CRONLOG"
echo "========================================" >> "$CRONLOG"
echo "$(date '+%Y-%m-%d %H:%M:%S') — Nightwatch started" >> "$CRONLOG"
echo "========================================" >> "$CRONLOG"

# If a log for today already exists, increment run number
if [ -f "$RUNLOG" ]; then
    RUN_COUNT=$(grep -c "^# Nightwatch Run" "$RUNLOG" 2>/dev/null || echo "0")
    RUN_NUM=$((RUN_COUNT + 1))
    RUNLOG="$LOGDIR/${DATE}-run${RUN_NUM}.md"
fi

# ── Execute Claude ─────────────────────────────────────────────
# --permission-mode dontAsk: Auto-denies tools NOT in allowedTools
# --allowedTools: Explicit tool permissions
#   NOTE: Do NOT use Bash patterns like Bash(mkdir:*) here!
#   Patterns are not correctly parsed in CLI arguments and will
#   block ALL Bash commands. Use plain "Bash" instead.
#   Security is enforced by nightwatch.md boundaries + max-turns + max-budget.
# --max-turns: Enough for 4+ project agents + controller
# --max-budget-usd: Cost cap for unattended execution
# --name: Session name for easy retrieval via /resume
#
# Output handling:
# - stdout -> RUNLOG (dated log) + CRONLOG (cumulative log)
# - stderr -> CRONLOG only (error messages)

claude -p "/nightwatch" \
    --permission-mode dontAsk \
    --allowedTools 'Read,Edit,Bash,Glob,Grep,Agent' \
    --max-turns "$MAX_TURNS" \
    --max-budget-usd "$MAX_BUDGET" \
    --name "nightwatch-$(date +%Y%m%d)" \
    2>>"$CRONLOG" | tee "$RUNLOG" >> "$CRONLOG"

EXIT_CODE=${PIPESTATUS[0]}

echo "" >> "$CRONLOG"
echo "$(date '+%Y-%m-%d %H:%M:%S') — Nightwatch finished (exit: $EXIT_CODE)" >> "$CRONLOG"
echo "Log saved: $RUNLOG" >> "$CRONLOG"
