#!/bin/bash
# Installs the Watch Party daemon, volume tool, config and Claude Code skill.
set -euo pipefail
cd "$(dirname "$0")"
command -v swiftc >/dev/null || { echo "swiftc not found — run: xcode-select --install"; exit 1; }
mkdir -p ~/.cache ~/logs ~/.config/watch-party ~/.claude/skills/watch-party ~/Library/LaunchAgents
swiftc -O -o ~/.cache/watch-party-bin src/watch-party.swift
swiftc -O -o ~/.cache/wp-vol src/wp-vol.swift
[ -f ~/.config/watch-party/exclude.txt ] || cp config/exclude.txt.example ~/.config/watch-party/exclude.txt
cp skill/SKILL.md ~/.claude/skills/watch-party/SKILL.md
PLIST=~/Library/LaunchAgents/com.rithvik.watch-party.plist
sed "s#__HOME__#$HOME#g" launchd/com.rithvik.watch-party.plist.template > "$PLIST"
launchctl bootout "gui/$(id -u)/com.rithvik.watch-party" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Installed. Log: ~/logs/watch-party.log — connect 2+ Bluetooth headphones and watch it build."
