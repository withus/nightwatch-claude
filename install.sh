#!/bin/bash
# Nightwatch Installer
# Sets up the Nightwatch memory consolidation system for Claude Code

set -euo pipefail

# ── Colors ──────────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

info()  { echo -e "${BLUE}[INFO]${NC} $1"; }
ok()    { echo -e "${GREEN}[OK]${NC} $1"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

# ── Pre-flight checks ──────────────────────────────────────
echo ""
echo "==================================="
echo "  Nightwatch Installer"
echo "  Memory consolidation for Claude Code"
echo "==================================="
echo ""

# Check for Claude CLI
if ! command -v claude &> /dev/null; then
    error "Claude Code CLI not found."
    echo "  Install it first: https://docs.anthropic.com/en/docs/claude-code"
    exit 1
fi
ok "Claude Code CLI found: $(which claude)"

# Check for cron (optional)
CRON_AVAILABLE=false
if command -v crontab &> /dev/null; then
    CRON_AVAILABLE=true
    ok "cron available"
else
    warn "cron not found — you can still run Nightwatch manually"
fi

# ── Determine script directory ──────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Verify source files exist
for f in nightwatch.md run.sh memory.md; do
    if [ ! -f "$SCRIPT_DIR/$f" ]; then
        error "Missing file: $SCRIPT_DIR/$f"
        exit 1
    fi
done
ok "All source files present"

# ── Install ─────────────────────────────────────────────────

# 1. Copy command to ~/.claude/commands/
COMMANDS_DIR="$HOME/.claude/commands"
mkdir -p "$COMMANDS_DIR"
cp "$SCRIPT_DIR/nightwatch.md" "$COMMANDS_DIR/nightwatch.md"
ok "Installed nightwatch.md -> $COMMANDS_DIR/"

# 2. Create nightwatch directory
NIGHTWATCH_DIR="$HOME/.claude/nightwatch"
mkdir -p "$NIGHTWATCH_DIR"
mkdir -p "$NIGHTWATCH_DIR/logs"

# 3. Copy run.sh and memory.md
cp "$SCRIPT_DIR/run.sh" "$NIGHTWATCH_DIR/run.sh"
chmod +x "$NIGHTWATCH_DIR/run.sh"
ok "Installed run.sh -> $NIGHTWATCH_DIR/ (executable)"

# Only copy memory.md if it doesn't exist (preserve learned rules)
if [ ! -f "$NIGHTWATCH_DIR/memory.md" ]; then
    cp "$SCRIPT_DIR/memory.md" "$NIGHTWATCH_DIR/memory.md"
    ok "Installed memory.md -> $NIGHTWATCH_DIR/"
else
    warn "memory.md already exists — skipping to preserve learned rules"
fi

# 4. Create trash directory
TRASH_DIR="$HOME/nightwatch/trash"
mkdir -p "$TRASH_DIR"
ok "Created trash directory: $TRASH_DIR"

echo ""
echo "==================================="
echo "  Installation complete!"
echo "==================================="
echo ""
echo "Files installed:"
echo "  $COMMANDS_DIR/nightwatch.md"
echo "  $NIGHTWATCH_DIR/run.sh"
echo "  $NIGHTWATCH_DIR/memory.md"
echo "  $NIGHTWATCH_DIR/logs/"
echo "  $TRASH_DIR"
echo ""

# ── Optional: Cron setup ───────────────────────────────────
if [ "$CRON_AVAILABLE" = true ]; then
    echo "Would you like to add a cron entry for nightly runs?"
    echo ""
    read -p "Add cron job? [y/N] " -n 1 -r
    echo ""

    if [[ $REPLY =~ ^[Yy]$ ]]; then
        read -p "Run at what hour? (0-23, default: 3) " CRON_HOUR
        CRON_HOUR="${CRON_HOUR:-3}"

        read -p "Run at what minute? (0-59, default: 7) " CRON_MINUTE
        CRON_MINUTE="${CRON_MINUTE:-7}"

        CRON_LINE="$CRON_MINUTE $CRON_HOUR * * * $NIGHTWATCH_DIR/run.sh"

        # Check if entry already exists
        if crontab -l 2>/dev/null | grep -q "nightwatch"; then
            warn "A nightwatch cron entry already exists. Skipping."
            echo "  Current entry: $(crontab -l | grep nightwatch)"
        else
            (crontab -l 2>/dev/null; echo "$CRON_LINE") | crontab -
            ok "Cron entry added: $CRON_LINE"
        fi
    else
        info "Skipping cron setup. Run manually with: claude /nightwatch"
    fi
fi

# ── Suggest dry-run ────────────────────────────────────────
echo ""
echo "==================================="
echo "  Next step: Run a dry-run!"
echo "==================================="
echo ""
echo "  claude /nightwatch --dry-run"
echo ""
echo "This will scan your projects and show what Nightwatch"
echo "would do — without changing any files."
echo ""
