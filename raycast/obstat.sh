#!/bin/bash

# @raycast.schemaVersion 1
# @raycast.title obstat
# @raycast.mode silent
# @raycast.packageName Obsidian
# @raycast.icon 📝
# @raycast.argument1 { "type": "text", "placeholder": "note" }

export PATH="/opt/homebrew/bin:$PATH"

exec "$HOME/setup/bin/obstat" "$1"
