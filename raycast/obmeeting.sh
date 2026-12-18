#!/bin/bash

# @raycast.schemaVersion 1
# @raycast.title obmeeting
# @raycast.mode silent
# @raycast.packageName Obsidian
# @raycast.icon 🗓️
# @raycast.argument1 { "type": "text", "placeholder": "meeting name" }

export PATH="/opt/homebrew/bin:$PATH"

title="$1"
if [ -z "$title" ]; then
  echo "Meeting name required"
  exit 1
fi

# Strip characters that are invalid in filenames / break wikilinks.
title=$(printf '%s' "$title" | tr -d '/\\:*?"<>|#^[]')

# Matches the vault's unique-note naming: daily/YYYY-MM-DD-HHMM_<Title>.md
name="$(date +%Y-%m-%d-%H%M)_${title}"
path="daily/${name}.md"

obsidian create path="$path" template="meeting template" || exit 1

# The meeting template has no `created` field; the vault's unique-note template does.
obsidian property:set name=created value="[[$(date +%F)]]" path="$path"

obsidian open path="$path"

obsidian daily:append content="- $(date +%H:%M) [[${name}]]"

# Bring Obsidian to the front.
open -a Obsidian
