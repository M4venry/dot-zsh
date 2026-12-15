#!/usr/bin/env bash
# Links the shared agent skills (~/.agents/skills, managed by `npx skills`) into
# ~/.claude/skills as symlinks. Nothing else: MCP servers and anything that could
# carry a credential are configured on the machine and never live in this repo.
set -euo pipefail
mkdir -p "$HOME/.claude/skills"
for dir in "$HOME"/.agents/skills/*/; do
  name=$(basename "$dir")
  target="$HOME/.claude/skills/$name"
  if [ -e "$target" ] || [ -L "$target" ]; then continue; fi
  ln -s "../../.agents/skills/$name" "$target" && echo "skill $name: linked"
done
