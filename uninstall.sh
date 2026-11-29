#!/bin/bash
launchctl bootout "gui/$(id -u)/com.rithvik.watch-party" 2>/dev/null || true
rm -f ~/Library/LaunchAgents/com.rithvik.watch-party.plist ~/.cache/watch-party-bin ~/.cache/wp-vol
rm -rf ~/.claude/skills/watch-party
echo "Removed. Config kept at ~/.config/watch-party (delete manually if wanted)."
