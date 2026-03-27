# Contributing to Nightwatch

Thanks for your interest in improving Nightwatch! Here's how you can help.

## Reporting Issues

Open a GitHub issue with:
- What happened (actual behavior)
- What you expected
- Your run log (sanitize project names and paths first!)
- Claude Code version (`claude --version`)

## Sharing Memory Rules

If you've discovered useful rules for `memory.md` that would benefit others, open a PR or issue with:
- The rule text
- Why it's needed (what problem it prevents)
- Whether it's a general rule or project-specific pattern

Example:

```markdown
## General Rules
- Files matching `*.tmp` or `*.swp`: SKIP always (editor artifacts, not project files)
```

## Improving the Decision Tree

The decision tree in `nightwatch.md` (Phase 3) determines what Nightwatch does with each finding. If you think a rule should be adjusted:

1. Describe the scenario
2. Explain what Nightwatch currently does
3. Explain what it should do instead
4. Ideally: include a dry-run log showing the problematic behavior

## Code Changes

1. Fork the repo
2. Create a feature branch (`git checkout -b improve-duplicate-detection`)
3. Make your changes
4. Test with `claude /nightwatch --dry-run` on your own projects
5. Open a PR with a description of what changed and why

### What to test

- Run `./install.sh` on a clean setup
- Run a dry-run with at least 2 projects
- Verify the log output format is complete (all sections present)

## Style Guidelines

- Documentation: English, clear, technical, no marketing language
- Shell scripts: `set -euo pipefail`, quote variables, use `$()` over backticks
- Markdown: GitHub-flavored, no emojis in code files

## License

By contributing, you agree that your contributions will be licensed under the MIT License.
