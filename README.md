# Kryptic Blackwall CET

A save editor for Cyberpunk 2077 on macOS. Unofficial fan tool: not affiliated with
CD PROJEKT RED, and not related to the Cyber Engine Tweaks mod.

## Install

1. Unzip `KrypticBlackwallCET-arm64.zip` and drag the app to Applications.
2. The app is not notarised by Apple, so macOS blocks the first launch. Open
   **System Settings → Privacy & Security** and click **Open Anyway**.
   If it still cannot read saves, run:
   `xattr -dr com.apple.quarantine "/Applications/Kryptic Blackwall CET.app"`

No .NET install is needed.

## Use

1. The app looks for your saves automatically. If it finds none, or you keep them
   elsewhere, use the folder button and pick your `saves` folder or the game folder.
2. Pick a save (reading it takes 10–15 seconds).
3. Change what you like, then press **Create New Save**.
4. In game, load the save whose name starts with `Blackwall_`.

Your existing saves are never edited. Still, keep a copy of your saves folder, and
note that Steam Cloud also uploads the new saves.

## Features

- Boosts and presets (health, RAM, armor, tank mode, critical hits and more)
- Level, street cred, attributes and unspent points
- Item spawner with search, and cyberdeck quickhack slots
- Unlock vehicles and fast travel points, add iconic weapons
- Save manager: duplicate, rename, show in Finder, back up all, move to Trash

## What has been tested

One Mac (Apple Silicon), Steam, game version 2.5.1, with Phantom Liberty.
Other setups are untested. Some boosts (charge jump, superhero landing, tank mode,
upload speed) have not been confirmed in game.
The level, attribute, point and item spawner edits have only been checked by re-reading
the written save, not in game. Iconic weapons and unlocks include
Phantom Liberty content.

## Build from source

Needs Xcode and the .NET 10 SDK: `./build.sh`. Output goes to `dist/`.

- `app/` SwiftUI front end
- `src/` C# engine
- `vendor/WolvenKit/` the parts of WolvenKit that read and write saves

## Licence

GPL-3.0 (see `LICENSE`), with MIT-licensed parts from CyberCAT-SimpleGUI.
If you pass the app on, make the source code available too.
