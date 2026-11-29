# watch-party

Two (or more) people, one Mac, one movie — each wearing their **own** Bluetooth headphones.

macOS can only send audio to one Bluetooth device at a time, unless you hand-build a Multi-Output Device in Audio MIDI Setup and rebuild it every time a pair connects or leaves. `watch-party` does that automatically, for any number of headphones, and ships as a [Claude Code](https://claude.com/claude-code) skill for quick control.

## What it does

- A small background daemon listens for audio-device changes (event-driven, no polling).
- When **2 or more** Bluetooth headphones are connected, it builds a Multi-Output device called **Watch Party** from all of them, enables drift correction, and makes it the default output.
- When fewer than 2 are connected, it removes Watch Party and falls back to the remaining pair (or the built-in speakers).
- Starts each pair at 75% volume, because Bluetooth sub-devices can be left at wildly different levels (one was at 25%).
- `wp-vol` adjusts **one person's** volume without touching the other's.

It deliberately does **not** auto-pair unknown devices. Pair each headphone once in System Settings; after that, opening the case near the Mac is all it takes.

## Requirements

- macOS (developed on macOS 26, Apple Silicon)
- Xcode command-line tools (`xcode-select --install`) for `swiftc`
- Optional: [Claude Code](https://claude.com/claude-code) for the `/watch-party` skill

## Install

```bash
git clone https://github.com/rithviksj/watch-party.git
cd watch-party
./install.sh
```

This compiles the daemon and volume tool into `~/.cache`, installs a LaunchAgent (`com.rithvik.watch-party`), copies the skill to `~/.claude/skills/watch-party`, and seeds `~/.config/watch-party/exclude.txt`. Remove with `./uninstall.sh`.

## Use

1. Pair each headphone once (System Settings → Bluetooth).
2. Take the AirPods out of their cases. Once two or more are connected, Watch Party appears and becomes the output (a few seconds, debounced).
3. Play your movie.

### Per-person volume

The macOS volume slider is **greyed out** for Multi-Output devices — macOS provides no master volume for them. Use:

```bash
~/.cache/wp-vol airpods-a +0.1   # relative step (name = case-insensitive substring)
~/.cache/wp-vol airpods-b 0.5        # absolute, 0.0–1.0
```

or just use each pair's own controls (iPhone volume buttons, stem/touch gestures).

### Excluding a device

Bluetooth speakers also count as outputs. List names (substring, case-insensitive, one per line) in `~/.config/watch-party/exclude.txt` to keep them out of the mix.

### Claude Code skill

`/watch-party` — `status`, `vol <name> <value>`, `exclude/include <name>`, `restart`, `on/off`, `rebuild`. It also triggers on plain language like "turn up my AirPods".

## How it works

```
Bluetooth headphones connect/disconnect
        │  (CoreAudio kAudioHardwarePropertyDevices listener, 3 s debounce)
        ▼
 watch-party daemon ── ≥2 BT outputs? ──yes──► create stacked aggregate "Watch Party"
        │                                       (1st device = clock master, rest drift-corrected)
        └──no──► destroy aggregate, restore default to single device / speakers
```

- Aggregate UID: `com.rithvik.watch-party` (stacked = multi-output, not a combined input).
- Volume uses the CoreAudio virtual main volume property (`vmvc`) on each Bluetooth device.

## Limitations

- **Lip-sync drift:** two Bluetooth links have independent latency. Drift correction helps, but one pair may lag slightly. If so, change which device is the clock master (`uids[0]` in `src/watch-party.swift`).
- **Microphone:** while connected as Bluetooth audio, the headphone mics aren't used for calls on the Mac.
- **Reconnect resets volumes** to the 75% starting level (`startVolume`).
- Can't verify actual sound from software — only that the device exists and is the default output. Confirm by ear.

## Logs

`~/logs/watch-party.log` — each build/removal with the device names and volume changes.

## License

MIT
