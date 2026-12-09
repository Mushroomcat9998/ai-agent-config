# ai-agent-config

One setup for Claude Code, Codex and OpenCode: four skills, a shared set of coding principles, and a small installer that wires each agent to them. Nothing here is specific to one project or company.

## What is inside

| Path | What it is |
|---|---|
| `skills/ship-feature` | Request or issue to plan (STOP for approval), then implement, review, fix, verify and write delivery drafts. Multi-phase plans run one plan phase per session. |
| `skills/ship-changes` | Existing code or a received review: `resolve`, `review` or `respond` mode, inferred from a short request. Shares its core with `ship-feature`. |
| `skills/verify-issues` | Verify issue or ticket outcomes with evidence, dry-run fixes or tracker updates, decide what can close. |
| `skills/web-recon` | Fetch and research public web content, escalating from curl to a real browser to hidden APIs. Per-site notes live in `skills/web-recon/domains/` and stay local (gitignored); only the template is tracked. |
| `guidelines/coding-principles.md` | The [Karpathy coding guidelines](https://github.com/multica-ai/andrej-karpathy-skills/blob/main/CLAUDE.md) verbatim, plus a short list of overrides. |
| `bin/close-new-browser-windows` | Runs a command, then closes the Firefox windows it opened (useful for browser based SSO logins). X11 only, needs `uv`. |

The skills are one file set for all three agents. `ship-feature` has a Runtimes section that maps sub-agent and model handling per agent.

## Install

```bash
./install.sh
```

It symlinks the skills into `~/.claude/skills` and `~/.codex/skills` (OpenCode reads `~/.claude/skills` too) and the helper into `~/.local/bin`. It copies the coding principles between `ai-agent-config` markers into `~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md`, and adds the file to the `instructions` list of `~/.config/opencode/opencode.json`. Replaced files are kept as `<name>.bak.<timestamp>`. Running it again only refreshes what changed.

Edit skills in this repo and every agent sees the change at once. After editing `guidelines/coding-principles.md`, run `./install.sh` again.

To try it without touching your setup: `HOME=$(mktemp -d) ./install.sh`.

## Notes

- OpenCode may also read `~/.claude/CLAUDE.md` as a fallback, so it can see the principles twice. That is harmless.
- Not included on purpose: memory files, API keys, provider and model settings.
