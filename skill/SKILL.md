---
name: watch-party
description: Control the multi-Bluetooth-headphone "Watch Party" setup on this laptop (dwaraka). Use when the user wants to check status, change one person's headphone volume, exclude/include a Bluetooth device, restart, pause, or troubleshoot shared audio for 2+ AirPods/headphones. Triggers - "watch party", "my volume", "increase <airpods name> volume", "movie with two airpods", "add another headphone".
---

# Watch Party — multi-headphone audio on dwaraka

A launchd daemon (`com.rithvik.watch-party`) auto-builds a Multi-Output device named **Watch Party** from ALL connected Bluetooth headphones (any N >= 2) and makes it the default output. With < 2 connected it removes Watch Party and falls back to the single pair / speakers. Pairing new headphones is manual (System Settings) — never auto-pair.

## Files
| What | Path |
|---|---|
| Daemon source | `~/.mcp/scripts/watch-party.swift` (binary: `~/.cache/watch-party-bin`) |
| Volume tool source | `~/.mcp/scripts/wp-vol.swift` (binary: `~/.cache/wp-vol`) |
| Exclude list (one name substring per line) | `~/.config/watch-party/exclude.txt` |
| Log | `~/logs/watch-party.log` |
| LaunchAgent | `~/Library/LaunchAgents/com.rithvik.watch-party.plist` |

## Commands (parse the user's args; default = status)

**status** — run and summarize in a small table (device | connected | volume):
```
tail -8 ~/logs/watch-party.log
SwitchAudioSource -a -t output; SwitchAudioSource -c -t output
launchctl list | grep watch-party
```
Healthy = daemon PID present, "Watch Party" in outputs and current default when 2+ headphones are connected.

**vol <name-substring> <value>** — per-person volume. `<value>` is absolute (`0.6`) or relative (`+0.1`, `-0.1`), range 0–1:
```
~/.cache/wp-vol <name-substring> <value>
```
Prints old -> new. Step relative changes by 0.1–0.15 unless told otherwise. If a binary is missing: `swiftc -O -o ~/.cache/wp-vol ~/.mcp/scripts/wp-vol.swift`. Warn before going above 0.9 (hearing safety). Note: the daemon resets every pair to 0.75 whenever it rebuilds Watch Party (a pair reconnecting) — re-apply if the user complains.

**exclude <name>** / **include <name>** — add/remove a line in `~/.config/watch-party/exclude.txt` (e.g. a Bluetooth speaker), then the next device change re-evaluates; or force with `restart`.

**restart** — `launchctl kickstart -k gui/$(id -u)/com.rithvik.watch-party`, wait ~8s, show log tail.

**off** / **on** — `launchctl bootout gui/$(id -u)/com.rithvik.watch-party` (stops; also leave the default output alone, tell the user to pick speakers if Watch Party is still selected) / `launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.rithvik.watch-party.plist`.

**rebuild** — after editing the swift source: `swiftc -O -o ~/.cache/watch-party-bin ~/.mcp/scripts/watch-party.swift` then `restart`.

## Facts to remember (don't re-derive)
- The macOS volume slider is greyed out for Multi-Output devices — unfixable. Per-person volume = `wp-vol` or the AirPods' own controls (iPhone buttons / stem).
- Low volume usually = a sub-device's own level (found 0.25 on one pair once), not Watch Party.
- Lip-sync drift between two BT devices is possible; first-connected device is the clock master, others use drift correction. If one pair lags, swap master order in `watch-party.swift` (`uids[0]`).
- AirPods must be OUT of the case to connect; they auto-reconnect when opened near the Mac.
- Old hand-made "Multi-Output Device" (includes laptop speakers) still exists; harmless, leave unless asked.
- Never claim audio works without the user confirming they hear it — we can verify device/default only, not sound.
