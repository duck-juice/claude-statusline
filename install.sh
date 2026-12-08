#!/usr/bin/env bash
# One-shot installer: links ~/.claude/statusline-command.sh to the script in
# this repo (so edits land in git directly) and wires up the statusLine block
# in ~/.claude/settings.json if it is missing.
# Usage:  bash install.sh
set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$SRC_DIR/statusline-command.sh"
DEST="$HOME/.claude"
SCRIPT="$DEST/statusline-command.sh"
SETTINGS="$DEST/settings.json"
CMD="bash ~/.claude/statusline-command.sh"

mkdir -p "$DEST"
chmod +x "$SRC"

# keep a backup if a real (non-link) script with different content is in the way
if [ -f "$SCRIPT" ] && [ ! -L "$SCRIPT" ] && ! cmp -s "$SRC" "$SCRIPT"; then
  bak="$SCRIPT.bak-$(date +%Y%m%d-%H%M%S)"
  mv "$SCRIPT" "$bak"
  echo "✓ backed up existing script → $bak"
fi
ln -sfn "$SRC" "$SCRIPT"
echo "✓ linked $SCRIPT → $SRC"

# dependency check
command -v jq  >/dev/null 2>&1 || echo "⚠ 'jq' not found — install it (brew install jq / apt install jq)"
command -v git >/dev/null 2>&1 || echo "⚠ 'git' not found — branch info will be hidden"

# add statusLine to settings.json only when absent (never overwrite an
# existing statusLine block)
if [ ! -f "$SETTINGS" ]; then
  printf '{\n  "statusLine": { "type": "command", "command": "%s" }\n}\n' "$CMD" > "$SETTINGS"
  echo "✓ created $SETTINGS"
elif command -v jq >/dev/null 2>&1; then
  if jq -e '.statusLine' "$SETTINGS" >/dev/null 2>&1; then
    echo "• statusLine already set — left unchanged: $(jq -c '.statusLine' "$SETTINGS")"
  else
    tmp="$(mktemp)"
    jq --arg cmd "$CMD" '.statusLine = {"type":"command","command":$cmd}' \
       "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
    echo "✓ added statusLine to $SETTINGS"
  fi
else
  echo "⚠ add this to $SETTINGS manually:"
  echo "  \"statusLine\": { \"type\": \"command\", \"command\": \"$CMD\" }"
fi

echo "Done. Restart Claude Code or run /statusline to apply."
