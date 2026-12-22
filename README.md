# Blackwall — Cyberpunk 2077 save editor for macOS

Unofficial. Not affiliated with CD PROJEKT RED.

- `app/` SwiftUI front end
- `src/` C# engine (`saves`, `info`, `apply` commands, JSON output)
- `vendor/WolvenKit/` the parts of WolvenKit used to read and write saves (GPL-3)

Build: `./build.sh` (Xcode and .NET 10 SDK), then open `dist/Blackwall.app`.
It never edits a save in place: every change is written to a new save folder.

Reading a save takes about 10 seconds. Some boosts (charge jump, superhero
landing, tank mode, upload speed) have not been confirmed in game.

Licences: GPL-3 (WolvenKit), and MIT parts from CyberCAT-SimpleGUI.
