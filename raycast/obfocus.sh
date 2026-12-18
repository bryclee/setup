#!/bin/bash

# @raycast.schemaVersion 1
# @raycast.title obfocus
# @raycast.mode silent
# @raycast.packageName Obsidian
# @raycast.icon 🎯
# @raycast.argument1 { "type": "text", "placeholder": "session name" }
# @raycast.argument2 { "type": "text", "placeholder": "minutes (default 30)", "optional": true }

export PATH="/opt/homebrew/bin:$PATH"

goal="$1"
mins="${2:-30}"

if [ -z "$goal" ]; then
  echo "Session name required"
  exit 1
fi

case "$mins" in
  ''|*[!0-9]*) echo "Minutes must be a number"; exit 1 ;;
esac

obsidian daily:append content="- $(date +%H:%M) 🎯 Focus: ${goal} (${mins}m)" || exit 1

enc=$(python3 -c 'import sys,urllib.parse;print(urllib.parse.quote(sys.argv[1]))' "$goal")
open "raycast://focus/start?goal=${enc}&duration=$((mins * 60))"
