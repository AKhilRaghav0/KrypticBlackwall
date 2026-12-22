![Kryptic Blackwall CET banner](docs/banner.jpg)

# Kryptic Blackwall CET

Kryptic Blackwall CET is a save editor for Cyberpunk 2077 on macOS. It lets you adjust your character, add items, change cyberware and quickhacks, and manage your saves through a native Mac interface. Edits are written to a new save so you can keep your original.

This is an unofficial fan project. It is not affiliated with CD PROJEKT RED and is unrelated to the Cyber Engine Tweaks mod.

## Download and first launch

Download `KrypticBlackwallCET-arm64.zip` from this repository’s [GitHub Releases page](../../releases). The app is built for Apple Silicon and requires macOS 14 or later. No separate .NET installation is needed to use the downloaded app.

1. Unzip `KrypticBlackwallCET-arm64.zip` and drag the app to Applications.
2. Open the app. It is not notarised by Apple, so macOS blocks the first launch. Open **System Settings → Privacy & Security** and click **Open Anyway**.
3. If it still cannot read saves, open Terminal and run:

   ```sh
   xattr -dr com.apple.quarantine "/Applications/Kryptic Blackwall CET.app"
   ```

## How to use

1. Make a backup of your saves before editing. You can copy the saves folder yourself or use **Backup All** in the app.
2. The app looks for your saves automatically. If it finds none, or you keep them elsewhere, use **Choose Folder** or the folder button and select your `saves` folder or the game folder.
3. Select a save from the sidebar. Reading it takes 10–15 seconds.
4. Choose a tab and make your changes. Presets only fill in the controls; **Revert** discards pending edits and re-reads the selected save.
5. Press **Create New Save** to write your changes.
6. In Cyberpunk 2077, load the save whose name starts with `Blackwall_`.

The usual save location is:

```text
~/Library/Application Support/CD Projekt Red/Cyberpunk 2077/saves
```

## Features

These controls are available in the app. See [Testing and limitations](#testing-and-limitations) for what has been checked in game.

### Build

Adjust health, RAM and armor bonuses, set your money, or use a preset. Boost controls cover health regeneration, netrunning, critical hits, stamina, reloading, movement, carry weight, cyberware capacity, tank mode, charge jump and superhero landing.

One-time actions let you maximise perks and skills, add iconic weapons, upgrade gear, increase magazine size, add crafting materials, and unlock vehicles and fast travel points.

![Build tab](docs/build.jpg)

*Build presets, stat bonuses, boosts and one-time actions.*

### Character

Edit level, street cred, attributes, and unspent attribute, perk and Relic points.

![Character tab](docs/character.jpg)

*Character progression and unspent points.*

### Cyberware

Choose replacement implants for cyberware slots by body area. The picker offers the best tier of each implant available in the catalogue. An implant may need to be removed and re-equipped at a ripperdoc before its effect appears in game.

![Cyberware tab](docs/cyberware.jpg)

*Installed cyberware and replacement implant choices.*

### Items

Search the item catalogue by category and queue items with quantities to add to the new save. Categories include weapons, cyberware, clothing, consumables, gadgets, mods, quickhacks, parts and materials.

![Items tab](docs/items.jpg)

*Search for items and choose what to add.*

### Cyberdeck

Change the quickhacks assigned to your equipped cyberdeck’s slots, choosing from the programs built into the app, including Blackwall Gateway.

![Cyberdeck tab](docs/cyberdeck.jpg)

*Quickhack assignments for the equipped cyberdeck.*

### Save management

Duplicate or rename a save, show it in Finder, back up all saves, or move a save to the Trash.

## Safety and backups

**Create New Save** writes an edited copy and leaves existing saves untouched. The separate **Rename** and **Trash** actions do change existing save folders, so use them with care.

Keep a separate copy of your saves folder before making changes. **Backup All** copies the saves folder to a dated folder under `~/Documents/CyberpunkSaveBackups/`.

Steam Cloud also uploads newly created saves. Moving a save to the Trash may remove its Steam Cloud copy too. You can restore a trashed save from the Mac’s Trash while it remains there.

## Testing and limitations

Testing has been limited to one Apple Silicon Mac, the Steam version of Cyberpunk 2077, game version 2.5.1, with Phantom Liberty. Other setups are untested.

- Charge jump, superhero landing, tank mode and upload speed boosts have not been confirmed in game.
- Level, attribute, point and item spawner edits have only been checked by re-reading the written save, not in game.
- Cyberware swapping has only been checked by re-reading the written save, not in game. An implant may need to be removed and re-equipped at a ripperdoc for its effect to appear.
- Iconic weapons and unlocks include Phantom Liberty content.

## Build from source

You need Xcode and the .NET 10 SDK. From the repository root, run:

```sh
./build.sh
```

The script builds the SwiftUI app and bundles the C# save engine with its .NET runtime. It produces `dist/Kryptic Blackwall CET.app` and `dist/KrypticBlackwallCET-arm64.zip` for Apple Silicon. The resulting app is locally signed, but not notarised by Apple.

### Project layout

| Path | Contents |
| --- | --- |
| `app/Sources/Blackwall/` | SwiftUI interface, editor state, save discovery and engine integration |
| `app/art/` | App artwork |
| `src/` | C# save engine |
| `src/Core/` | Save editing logic |
| `src/Resources/` | Data used by the engine |
| `vendor/WolvenKit/` | WolvenKit components used to read and write saves |
| `docs/` | README banner and screenshots |
| `build.sh` | App packaging script |
| `dist/` | Build output |

## Credits

- **WolvenKit** provides the save reading and writing components included in this project. See [LICENSE-WolvenKit-GPL3](LICENSE-WolvenKit-GPL3).
- **CyberCAT-SimpleGUI** provides MIT-licensed parts used in this project. See [LICENSE-CyberCAT-SimpleGUI-MIT](LICENSE-CyberCAT-SimpleGUI-MIT).
- The artwork was generated with AI.

## Licence

This project is licensed under GPL-3.0; see [LICENSE](LICENSE). It includes MIT-licensed parts from CyberCAT-SimpleGUI. If you redistribute the app, make the corresponding source code available too and retain the applicable licence notices.
