# Agent-Reach (https://github.com/Panniantong/Agent-Reach)

Read-only CLI for platform content. Installed 2026-11-13: `uv tool install https://github.com/Panniantong/Agent-Reach/releases/download/v1.6.1/agent-reach.zip` → `~/.local/bin/agent-reach`; state in `~/.agent-reach/`. The PyPI package `agent-reach` is NOT this project.

Its own skill text ships at `~/.local/share/uv/tools/agent-reach/lib/python3.13/site-packages/agent_reach/skill/SKILL_en.md` (+ `references/sessions.md`, `capabilities.md`, `maintenance.md`); read `capabilities.md` when judging completeness per platform.

## Use

```bash
agent-reach channels                       # every channel, action, param (JSON)
agent-reach read <url>                     # picks channel from URL
agent-reach <channel> <action> [args] [--limit N] [--timeout S] [--backend public-web|<tool>]
agent-reach doctor --text                  # local status, no network
agent-reach check <channel> --text         # one live test
```

Channels not yet added try anonymous public web first (`backend: public-web`). Snippets / page shells / comment counts / subtitle track lists are not body text: say which you actually got.

## Error codes → action

| code | action |
|---|---|
| `NEED_SETUP` | `agent-reach add <channel>` only after the user agrees (installs tools); keys: user runs `agent-reach configure <key>` in their own terminal |
| `NEED_LOGIN` | keep results so far; tell user; `agent-reach login <channel>` opens a window, the user logs in themselves (secondary account recommended) |
| `PLATFORM_BLOCKED` | stop; user resolves on the official page; don't switch accounts/backends |
| `RATE_LIMITED` | wait `retry_after_seconds`; don't switch backends |
| `BUSY` / `TIMEOUT` | retry later once / `doctor --text`; no loops |
| `UPSTREAM_BROKEN` | tell user; `agent-reach update` once only with consent |
| `NOT_FOUND` / `BAD_INPUT` | fix link / args (`channels`) |

Concurrency built in: ≤2 per platform, ≤4 total, same-platform searches ≥10 s apart; safe to call from parallel sub-agents.

## Never without asking the user

`agent-reach setup`, `add`, `update`, `login`, `uninstall` (show `uninstall --dry-run` first). Login copies a site's session from the user's Chrome (via the OpenCLI extension) into its dedicated browser.
