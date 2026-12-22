![Kryptic Blackwall banner](docs/banner.jpg)

# Kryptic Blackwall

Kryptic Blackwall is a save editor for Cyberpunk 2077 on macOS. It lets you adjust your character, add items, change cyberware and quickhacks, and manage your saves through a native Mac interface. Edits are written to a new save so you can keep your original.

This is an unofficial fan project. It is not affiliated with CD PROJEKT RED.

> The screenshots show the current source. The v0.3.0 download has the older interface.

## Supported versions

| Setup | Status |
| --- | --- |
| Cyberpunk 2077 2.5.1, Steam on Mac, with Phantom Liberty | Tested |
| Other game versions | Not tested |
| Other stores | Not tested |
| Without Phantom Liberty | Not tested |

Requires macOS 14 or later on Apple Silicon. Intel Macs are not supported.

## Download and first launch

Download `KrypticBlackwall-arm64.dmg` from this repository’s [GitHub Releases page](../../releases). The app is built for Apple Silicon and requires macOS 14 or later. No separate .NET installation is needed to use the downloaded app.

1. Open `KrypticBlackwall-arm64.dmg` and drag the app onto the Applications folder.
2. Open the app. It is not notarised by Apple, so macOS blocks the first launch. Open **System Settings → Privacy & Security** and click **Open Anyway**.
3. If it still cannot read saves, open Terminal and run:

   ```sh
   xattr -dr com.apple.quarantine "/Applications/Kryptic Blackwall.app"
   ```

## How to use

1. Make a backup of your saves before editing. You can copy the saves folder yourself or use **Back up all** on **Save Manager**.
2. The app looks for your saves automatically. If it finds none, or you keep them elsewhere, use **Choose folder** on **Settings** and select your `saves` folder or the game folder.
3. Select a save from the save picker in the sidebar. Reading it takes 10–15 seconds.
4. Use the sidebar to open **Overview**, **Character**, **Cyberware**, **Cyberdeck**, **Inventory** or **World** and make your changes. **Inventory** has **Carried**, **Stash** and **Add items** pages. Use **Save Manager** to manage saves and **Settings** to choose the saves folder. Presets only fill in the controls; **Revert** discards pending edits and re-reads the selected save.
5. Press **Create new save** at the foot of the sidebar. A progress card shows while the save is written and checked, then lists what changed.
6. In Cyberpunk 2077, load the save whose name starts with `Blackwall_`.

The usual save location is:

```text
~/Library/Application Support/CD Projekt Red/Cyberpunk 2077/saves
```

## Features

These controls are available in the app. See [Testing and limitations](#testing-and-limitations) for what has been checked in game.

### Overview

Adjust health, RAM and armor bonuses, set your money, or use a preset. Boost controls cover health regeneration, netrunning, critical hits, stamina, reloading, movement, carry weight, cyberware capacity, tank mode, charge jump and superhero landing.

Six playstyle builds — Netrunner, Sandevistan solo, Solo tank, Tech engineer, Stealth katana and Smart gunner — fill in level 60, street cred 50, attributes and implants. Netrunner also fills in quickhacks. Perks you already own stay as they are. Sandevistan and Berserk builds replace the cyberdeck, so quickhacks cannot be used with them.

One-time actions let you maximise perks and skills, add iconic weapons, upgrade gear, increase magazine size, and add crafting materials.

![Overview page](docs/overview.jpg)

*Overview presets, stat bonuses, boosts and one-time actions.*

### Character

Edit level, street cred, attributes, and unspent attribute, perk and Relic points.

![Character page](docs/character.jpg)

*Character progression and unspent points.*

### Cyberware

Choose replacement implants for cyberware slots by body area. The picker offers the best tier of each implant available in the catalogue. An implant may need to be removed and re-equipped at a ripperdoc before its effect appears in game.

![Cyberware page](docs/cyberware.jpg)

*Installed cyberware and replacement implant choices.*

### Cyberdeck

Change the quickhacks assigned to your equipped cyberdeck’s slots, choosing from the programs built into the app, including Blackwall Gateway.

![Cyberdeck page](docs/cyberdeck.jpg)

*Quickhack assignments for the equipped cyberdeck.*

### Inventory

#### Carried

Search what you carry, change stack amounts, send weapons and clothing to the stash, or delete items. Equipped gear, quest items and money are not listed.

![Inventory — Carried page](docs/inventory.jpg)

*Carried items, stack amounts and stash actions.*

#### Stash

Take items back out of the stash.

![Inventory — Stash page](docs/stash.jpg)

*Items waiting in the stash.*

#### Add items

Search the item catalogue by category and queue items with quantities to add to the new save. Categories include weapons, cyberware, clothing, consumables, gadgets, mods, quickhacks, parts and materials.

![Inventory — Add items page](docs/add-items.jpg)

*The item catalogue by category.*

### World

Move the game clock forward to a chosen hour, copy V's look from another save of the same body type, or unlock vehicles and fast travel points. Copying V's look is experimental.

Experimental relationship flags are available for Judy, Panam, River, Kerry and Johnny. Quests may overwrite these flags.

![World page](docs/world.jpg)

*Game clock, experimental look copying, unlocks and relationship flags.*

### Save Manager

Duplicate or rename a save, show it in Finder, back up all saves, or move a save to the Trash.

![Save Manager page](docs/saves.jpg)

*Save management and backups.*

### Settings

Choose the saves folder, refresh the list and see the app version.

### Saving

![Writing save card](docs/saving.jpg)

*The save is written, then read back to check it.*

![Save created card](docs/created.jpg)

*What changed, with a shortcut to the new save in Finder.*

## How it compares

As of December 2026, based on each project's README:

| Editor | Focus and requirements |
| --- | --- |
| [CyberCAT-SimpleGUI](https://github.com/Deweh/CyberCAT-SimpleGUI#readme) | An established editor with far deeper item and appearance editing than Kryptic Blackwall. Requires the Windows .NET Desktop Runtime. |
| [Nightshift Save Studio](https://github.com/Squ1ggs/Nightshift-Save-Studio#readme) | A feature-rich editor for Windows PC and Xbox saves. |
| [Ripperdoc](https://github.com/fletcherholt/ripperdoc#readme) | Built for Steam Deck. It can also run on macOS from source with Python. |

Kryptic Blackwall focuses on a native Mac app, delivered as a drag-to-Applications disk image. The downloaded app needs no Python, separate .NET installation, Terminal setup or Windows virtual machine. See [Download and first launch](#download-and-first-launch) for the macOS first-launch steps, including a Terminal command if save access remains blocked.

It finds the Mac saves folder automatically and always writes edits to a new save. It offers one-click presets and boosts, and puts quickhacks, including Blackwall Gateway, straight into your cyberdeck's slots.

It does not yet have an appearance editor, only copying V's look from another save. It does not yet support editing the stats of individual items. It offers only a few relationship flags, not general quest fact editing. If you want deeper editing, the other tools are good choices where they run; check their READMEs for the features you need.

## Safety and backups

**Create new save** writes an edited copy and leaves existing saves untouched. The separate **Rename** and **Trash** actions do change existing save folders, so use them with care.

Keep a separate copy of your saves folder before making changes. **Back up all** copies the saves folder to a dated folder under `~/Documents/CyberpunkSaveBackups/`.

Steam Cloud also uploads newly created saves. Moving a save to the Trash may remove its Steam Cloud copy too. You can restore a trashed save from the Mac’s Trash while it remains there.

## Testing and limitations

Testing has been limited to one Apple Silicon Mac, the Steam version of Cyberpunk 2077, game version 2.5.1, with Phantom Liberty. Other setups are untested.

- Charge jump, superhero landing, tank mode and upload speed boosts have not been confirmed in game.
- Level, attribute, point and item spawner edits have only been checked by re-reading the written save, not in game.
- Cyberware swapping has only been checked by re-reading the written save, not in game. An implant may need to be removed and re-equipped at a ripperdoc for its effect to appear.
- Playstyle builds, inventory changes, stash actions and relationship flags have only been checked by re-reading the written save, not in game.
- World page changes have only been checked by re-reading the written save, not in game.
- Iconic weapons and unlocks include Phantom Liberty content.

## Build from source

You need Xcode and the .NET 10 SDK. From the repository root, run:

```sh
./build.sh
```

The script builds the SwiftUI app and bundles the C# save engine with its .NET runtime. It produces `dist/Kryptic Blackwall.app` and `dist/KrypticBlackwall-arm64.zip` for Apple Silicon. The resulting app is locally signed, but not notarised by Apple.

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
- The logo and sidebar icons were generated with AI (`app/art/logo-source.png`, `app/art/icons-source.png`). The welcome art, README banner and installer window are drawn by code: `app/art/hero.swift`, `app/art/readme-banner.swift` and `app/dmg/background.swift`.

## Licence

This project is licensed under GPL-3.0; see [LICENSE](LICENSE). It includes MIT-licensed parts from CyberCAT-SimpleGUI. If you redistribute the app, make the corresponding source code available too and retain the applicable licence notices.
