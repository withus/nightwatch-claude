# Troubleshooting

Common issues and their solutions, discovered during development and real-world usage.

---

## 1. Write tool blocked in dontAsk mode

**Symptom:** Claude reports that it cannot write log files or create new files.

**Cause:** Claude Code has built-in path protection for `~/.claude/`. In `dontAsk` mode (which Nightwatch uses for unattended execution), the Write tool is blocked for ALL paths.

**Solution:** Nightwatch outputs its log to stdout. The wrapper script `run.sh` captures this output and saves it as a dated log file. No Write tool needed.

**Key insight:** This is by design — Claude Code protects its own configuration directory. Work WITH this limitation, not against it.

---

## 2. Bash patterns don't work in CLI arguments

**Symptom:** Using `--allowedTools 'Bash(mkdir:*),Bash(cp:*)'` blocks ALL Bash commands instead of only allowing the specified ones.

**Cause:** Bash tool patterns (e.g., `Bash(mkdir:*)`) are only correctly parsed in `settings.json`. When passed via the `--allowedTools` CLI argument, the parentheses and wildcards are not interpreted correctly, causing the entire Bash tool to be blocked.

**Solution:** Use `Bash` without any pattern in `--allowedTools`:

```bash
# WRONG — blocks all Bash commands:
--allowedTools 'Read,Edit,Bash(mkdir:*),Bash(cp:*),Glob,Grep,Agent'

# CORRECT — allows all Bash commands:
--allowedTools 'Read,Edit,Bash,Glob,Grep,Agent'
```

Security is enforced through the Nightwatch command's boundaries (WILL/WILL NOT lists), `--max-turns`, and `--max-budget-usd` instead of tool-level restrictions.

---

## 3. Agent reports tools as blocked without trying them

**Symptom:** The agent says "Edit is blocked in dontAsk mode" or "I cannot use Bash" without actually attempting the tool call.

**Cause:** LLM overgeneralization. When one tool (e.g., Write) fails due to path protection, the agent assumes all similar write-like tools are also blocked — even though Edit and Bash work fine for project paths outside `~/.claude/`.

**Solution:** Add an explicit tool availability section to the command. In `nightwatch.md`, Phase 4 now includes:

```
### Available tools (IMPORTANT — read this before giving up!)
These tools are AVAILABLE and WORK in dontAsk mode:
- **Edit** — WORKS for project paths! Only ~/.claude/ is blocked
- **Bash** — ALL shell commands work for project paths
```

This reinforced instruction prevents the agent from giving up prematurely.

---

## 4. Abbreviated log instead of complete format

**Symptom:** Claude outputs only a summary paragraph or an "insight" instead of the full structured Markdown log with all required sections.

**Cause:** The agent tries to be helpful by summarizing, which conflicts with the requirement for a machine-parseable, structured log that `run.sh` saves to disk.

**Solution:** Phase 5 in `nightwatch.md` now includes explicit instructions:

```
ALWAYS output the COMPLETE structured log — NO summary, NO shortcut!
The log MUST use the exact Markdown format with ALL sections.
```

The emphasis on "EVERY section is mandatory" ensures consistent log output.

---

## 5. Sub-agent reports directory as missing when it exists

**Symptom:** A project scanner agent says "directory not found" or "project path does not exist" for a path that clearly exists on disk.

**Cause:** Path interpolation errors in multi-agent workflows. When variable substitution happens across agent boundaries, paths can get corrupted or point to the wrong location.

**Solution:** Two approaches:
1. **For known projects:** Use a hardcoded project table with full absolute paths + validate each path before spawning the agent
2. **For dynamic discovery:** Validate paths with `test -d` before passing them to agents:

```bash
for dir in "$BASE_DIR"/*/; do
  if [ -d "$dir/.claude" ]; then
    # Path confirmed — safe to pass to agent
    echo "Scanning: $dir"
  fi
done
```

---

## 6. Cron job runs but produces no output

**Symptom:** The cron log shows "Nightwatch started" and "Nightwatch finished" but the run log is empty or missing.

**Possible causes:**
- `claude` CLI not in PATH for cron environment
- Missing environment variables (HOME, PATH)
- Claude CLI requires authentication that isn't available in cron context

**Solution:** Ensure `run.sh` uses the full path to the Claude CLI:

```bash
# In run.sh, use full path:
/usr/bin/claude -p "/nightwatch" ...

# Or add to the top of run.sh:
export PATH="$HOME/.local/bin:$PATH"
```

Also verify that Claude CLI authentication persists (check `claude auth status`).

---

## 7. Lock file prevents execution after crash

**Symptom:** Nightwatch refuses to start with "already running" message, but no Nightwatch process is actually running.

**Cause:** A previous run crashed without cleaning up its lock file at `/tmp/nightwatch.lock`.

**Solution:** The lock file includes a PID check — if the PID in the lock file is not running, the stale lock is automatically removed. If this still fails:

```bash
# Manual cleanup:
rm /tmp/nightwatch.lock

# Then re-run:
~/.claude/nightwatch/run.sh
```

---

## Getting Help

If you encounter an issue not listed here:

1. Check the run log in `~/.claude/nightwatch/logs/` for error details
2. Check the cron log at `~/.claude/nightwatch/logs/cron.log` for wrapper-level errors
3. Run a dry-run first: `/nightwatch --dry-run` to see what would happen
4. Open an issue on GitHub with the relevant log output (sanitize any sensitive paths/project names first)
