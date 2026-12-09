#!/usr/bin/env bash
# Idempotent installer. Skills and the helper script are symlinked to this repo, so editing them here
# updates every agent. The coding principles are copied into each agent's global instruction file
# between markers and refreshed on every run. Anything replaced is kept as <name>.bak.<timestamp>.
# Set HOME to a scratch directory to try it without touching your real setup.
set -euo pipefail

REPO=$(cd "$(dirname "$0")" && pwd)
GUIDE="$REPO/guidelines/coding-principles.md"

link() { # link <target> <link-path>
  if [ "$(readlink -f "$2" 2>/dev/null || true)" = "$(readlink -f "$1")" ]; then return; fi
  mkdir -p "$(dirname "$2")"
  if [ -e "$2" ] || [ -L "$2" ]; then mv "$2" "$2.bak.$(date +%s)"; fi
  ln -s "$1" "$2"
  echo "linked $2"
}

# Skills: Claude Code reads ~/.claude/skills, Codex reads ~/.codex/skills, OpenCode also reads ~/.claude/skills.
for s in "$REPO"/skills/*/; do
  s=$(basename "$s")
  link "$REPO/skills/$s" "$HOME/.claude/skills/$s"
  link "$REPO/skills/$s" "$HOME/.codex/skills/$s"
done

link "$REPO/bin/close-new-browser-windows" "$HOME/.local/bin/close-new-browser-windows"

# Coding principles: Claude Code reads CLAUDE.md, Codex reads AGENTS.md. Neither imports files, so inline a marked block.
sync_block() { # sync_block <file>
  mkdir -p "$(dirname "$1")"
  BLOCK_FILE="$1" GUIDE="$GUIDE" python3 - <<'PY'
import os, re
p, g = os.environ["BLOCK_FILE"], os.environ["GUIDE"]
b, e = "<!-- ai-agent-config:begin -->", "<!-- ai-agent-config:end -->"
block = f"{b}\n{open(g).read().rstrip()}\n{e}\n"
s = open(p).read() if os.path.exists(p) else ""
pat = re.compile(re.escape(b) + r".*?" + re.escape(e) + r"\n?", re.S)
new = pat.sub(lambda _: block, s) if pat.search(s) else (s.rstrip("\n") + "\n\n" if s else "") + block
if new != s:
    open(p, "w").write(new)
    print("updated", p)
PY
}
sync_block "$HOME/.claude/CLAUDE.md"
sync_block "$HOME/.codex/AGENTS.md"

# OpenCode: load the same file through the `instructions` list of its global config.
OC_JSON="$HOME/.config/opencode/opencode.json"
mkdir -p "$(dirname "$OC_JSON")"
OC_JSON="$OC_JSON" GUIDE="$GUIDE" python3 - <<'PY'
import json, os
p, g = os.environ["OC_JSON"], os.environ["GUIDE"]
c = json.load(open(p)) if os.path.exists(p) else {"$schema": "https://opencode.ai/config.json"}
ins = c.setdefault("instructions", [])
if g not in ins:
    ins.append(g)
    json.dump(c, open(p, "w"), indent=2, ensure_ascii=False)
    print("added", g, "to", p)
PY
echo done
