import SwiftUI

/// An on/off boost made of one or more game stats. `key` tells whether it is already on.
struct Boost: Identifiable {
    let id, title, detail, key: String
    let values: [String: Double]
    
    /// The game keeps small modifiers of its own on some stats, so only a value near ours counts as "on".
    func isOn(_ stats: [String: Double]) -> Bool { (stats[key] ?? 0) >= (values[key] ?? 1) / 2 }
}

let boosts: [Boost] = [
    Boost(id: "tank", title: "Tank mode", detail: "Damage reduction, resistances, immunities", key: "DamageReduction", values: [
        "DamageReduction": 0.9, "DamageReductionExplosion": 0.9, "DamageReductionMelee": 0.9, "DamageReductionQuickhacks": 0.9,
        "DamageReductionDamageOverTime": 0.9, "PhysicalResistance": 90, "ThermalResistance": 90, "ElectricResistance": 90,
        "ChemicalResistance": 90, "ExplosionResistance": 90, "MeleeResistance": 90, "HasImmunityToNPCQuickhacks": 1,
        "KnockdownImmunity": 1, "HasStunImmunity": 1, "BurningImmunity": 1, "ElectrocuteImmunity": 1, "PoisonImmunity": 1,
        "BleedingImmunity": 1, "EMPImmunity": 1, "BlindImmunity": 1, "HealthInCombatRegenEnabled": 1, "HealthInCombatRegenRateMult": 20]),
    Boost(id: "capacity", title: "Cyberware capacity", detail: "+500 room for implants", key: "Humanity", values: ["Humanity": 500]),
    Boost(id: "regen", title: "Fast health regen", detail: "Health comes back quickly", key: "HealthGeneralRegenRateMult", values: ["HealthGeneralRegenRateMult": 20]),
    Boost(id: "netrunner", title: "Fast netrunning", detail: "RAM recovery, upload and cooldown", key: "QuickhacksCooldownReduction", values: ["MemoryRegenRateMult": 100, "QuickHackUploadTimeDecrease": 0.8, "QuickhacksCooldownReduction": 0.9]),
    Boost(id: "crit", title: "Always critical", detail: "100% crit chance, +500 crit damage", key: "CritChance", values: ["CritChance": 100, "CritDamage": 500]),
    Boost(id: "stamina", title: "Unlimited stamina", detail: "Sprint and dodge freely", key: "CanIgnoreStamina", values: ["CanIgnoreStamina": 1]),
    Boost(id: "reload", title: "Auto reload", detail: "Guns reload by themselves", key: "HasAutoReloader", values: ["HasAutoReloader": 1]),
    Boost(id: "speed", title: "Faster movement", detail: "+1.5 top speed", key: "MaxSpeed", values: ["MaxSpeed": 1.5]),
    Boost(id: "carry", title: "Unlimited carry weight", detail: "+100000 capacity", key: "CarryCapacity", values: ["CarryCapacity": 100000]),
    Boost(id: "charge", title: "Charge jump", detail: "Hold jump to go high", key: "HasChargeJump", values: ["HasChargeJump": 1]),
    Boost(id: "landing", title: "Superhero landing", detail: "Hero landing from heights", key: "HasSuperheroFall", values: ["HasSuperheroFall": 1]),
]

let actions: [(key: String, title: String)] = [
    ("perks", "Max every perk"), ("skills", "Max the five skills"), ("iconics", "Add iconic weapons"),
    ("upgrade", "Upgrade all gear to Tier 5++"), ("magazines", "9999-round magazines"), ("materials", "10000 crafting materials"),
    ("vehicles", "Unlock all vehicles"), ("fastTravel", "Unlock fast travel points"),
]

@MainActor final class Model: ObservableObject {
    @Published var saves: [Save] = []
    @Published var folder = SaveFolder.initial
    @Published var selection: String?
    @Published var info: Info?
    @Published var health = 0.0
    @Published var ram = 0.0
    @Published var armor = 0.0
    @Published var money = ""
    @Published var on: Set<String> = []
    @Published var chosenActions: Set<String> = []
    @Published var slots: [String] = []
    @Published var character: [String: Int] = [:]
    @Published var catalog: [Item] = []
    @Published var cart: [Item: Int] = [:]
    /// New cyberware, keyed "area|slot".
    @Published var ware: [String: String] = [:]
    /// Inventory edits, by item key.
    @Published var removed: Set<String> = []
    @Published var stashed: Set<String> = []
    @Published var amounts: [String: String] = [:]
    @Published var romance: Set<String> = []
    @Published var unstash: Set<String> = []
    /// "" keeps the clock or the appearance as it is.
    @Published var hour = ""
    @Published var look = ""
    @Published private var working = 0
    var busy: Bool { working > 0 }
    @Published var message: String?
    @Published var writing = false
    @Published var receipt: Receipt?

    func chooseFolder() async {
        guard let picked = SaveFolder.ask() else { return }
        guard let found = SaveFolder.resolve(picked) else {
            message = "No Cyberpunk 2077 saves found there. The saves folder is usually in ~/Library/Application Support/CD Projekt Red/Cyberpunk 2077/saves."
            return
        }
        SaveFolder.remember(found)
        folder = found
        selection = nil
        info = nil
        await reload()
    }

    func reload(select: String? = nil) async {
        guard let folder else { return }
        do {
            saves = try await Engine.run([Save].self, ["saves", folder])
            let next = select ?? (saves.contains { $0.path == selection } ? selection : saves.first?.path)
            // A new selection is loaded by the view; only re-read here when it stayed the same.
            if next == selection { await load() } else { selection = next }
        } catch { message = error.localizedDescription }
    }

    func load() async {
        info = nil
        guard let path = selection else { return }
        working += 1
        defer { working -= 1 }
        do {
            let loaded = try await Engine.run(Info.self, ["info", path])
            guard path == selection, !Task.isCancelled else { return }
            info = loaded
            health = loaded.stats["Health"] ?? 0
            ram = loaded.stats["Memory"] ?? 0
            armor = loaded.stats["Armor"] ?? 0
            money = String(loaded.money)
            on = Set(boosts.filter { $0.isOn(loaded.stats) }.map(\.id))
            chosenActions = []
            slots = loaded.slots
            character = loaded.character
            cart = [:]
            ware = [:]
            unstash = []
            hour = ""
            look = ""
            removed = []
            stashed = []
            amounts = [:]
            romance = Set(loaded.relationships)
        } catch { message = error.localizedDescription }
    }

    /// Only what differs from the loaded save is sent, so untouched values stay exactly as they are.
    var changes: [String: Any] {
        guard let info else { return [:] }
        var stats: [String: Double] = [:]
        for (key, value) in [("Health", health), ("Memory", ram), ("Armor", armor)] where abs(value - (info.stats[key] ?? 0)) > 0.5 {
            stats[key] = value.rounded()
        }
        for boost in boosts {
            let was = boost.isOn(info.stats)
            if was != on.contains(boost.id) {
                for (key, value) in boost.values { stats[key] = was ? 0 : value }
            }
        }
        var result: [String: Any] = [:]
        if !stats.isEmpty { result["stats"] = stats }
        if !chosenActions.isEmpty { result["actions"] = Dictionary(uniqueKeysWithValues: chosenActions.map { ($0, true) }) }
        if let amount = UInt32(money), amount != info.money { result["money"] = min(amount, UInt32(Int32.max)) }
        var changedSlots: [String: String] = [:]
        for (index, id) in slots.enumerated() where id != info.slots[index] { changedSlots[String(index)] = id }
        if !changedSlots.isEmpty { result["slots"] = changedSlots }
        let edited = character.filter { info.character[$0.key] != $0.value }
        if !edited.isEmpty { result["character"] = edited }
        if !unstash.isEmpty { result["unstash"] = Array(unstash) }
        if let value = Int(hour) { result["hour"] = value }
        if !look.isEmpty { result["look"] = look }
        if !removed.isEmpty { result["remove"] = Array(removed) }
        if !stashed.isEmpty { result["stash"] = Array(stashed) }
        if !newAmounts.isEmpty { result["quantity"] = newAmounts }
        let flipped = romance.symmetricDifference(info.relationships)
        if !flipped.isEmpty { result["relationships"] = Dictionary(uniqueKeysWithValues: flipped.map { ($0, romance.contains($0)) }) }
        if !ware.isEmpty {
            result["cyberware"] = ware.compactMap { key, id -> [String: Any]? in
                let parts = key.split(separator: "|")
                guard parts.count == 2, let slot = Int(parts[1]) else { return nil }
                return ["area": String(parts[0]), "slot": slot, "id": id]
            }
        }
        if !cart.isEmpty { result["give"] = cart.map { ["id": $0.key.id, "qty": $0.value] as [String: Any] } }
        return result
    }

    /// One-tap setups. They only fill in the controls; nothing is written until "Create New Save".
    func preset(health: Double, ram: Double, armor: Double, boosts wanted: Set<String>) {
        self.health = health
        self.ram = ram
        self.armor = armor
        on = wanted
    }

    /// Amounts that really differ, leaving out items that are being removed or stashed.
    var newAmounts: [String: Int] {
        var result: [String: Int] = [:]
        for item in info?.backpack ?? [] where !removed.contains(item.key) && !stashed.contains(item.key) {
            if let amount = amounts[item.key].flatMap({ Int($0) }), amount > 0, amount != item.quantity { result[item.key] = amount }
        }
        return result
    }

    var changeCount: Int {
        guard let info else { return 0 }
        let numbers = [("Health", health), ("Memory", ram), ("Armor", armor)].filter { abs($0.1 - (info.stats[$0.0] ?? 0)) > 0.5 }.count
        let toggled = boosts.filter { $0.isOn(info.stats) != on.contains($0.id) }.count
        let deck = zip(slots, info.slots).filter { $0 != $1 }.count
        let cash = (UInt32(money).map { $0 != info.money } ?? false) ? 1 : 0
        let edited = character.filter { info.character[$0.key] != $0.value }.count
        return numbers + toggled + deck + cash + edited + cart.count + ware.count + chosenActions.count
            + unstash.count + (hour.isEmpty ? 0 : 1) + (look.isEmpty ? 0 : 1) + removed.count + stashed.count + newAmounts.count + romance.symmetricDifference(info.relationships).count
    }

    func loadCatalog() async {
        guard catalog.isEmpty else { return }
        do { catalog = try await Engine.run([Item].self, ["items"]) } catch { message = error.localizedDescription }
    }

    // MARK: Save files. These only copy, rename or move whole save folders.

    var selected: Save? { saves.first { $0.path == selection } }

    private func manage(_ work: () throws -> String?) async {
        do { let next = try work(); await reload(select: next) } catch { message = error.localizedDescription }
    }

    func duplicate() async {
        guard let save = selected, let folder else { return }
        await manage {
            var target = "\(folder)/\(save.name)_copy", n = 2
            while FileManager.default.fileExists(atPath: target) { target = "\(folder)/\(save.name)_copy\(n)"; n += 1 }
            try FileManager.default.copyItem(atPath: save.path, toPath: target)
            return target
        }
    }

    func rename(to name: String) async {
        guard let save = selected, let folder else { return }
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, clean != save.name else { return }
        guard !clean.contains("/"), !clean.contains(":"), !clean.hasPrefix(".") else { message = "That name has characters a folder can't use."; return }
        await manage {
            try FileManager.default.moveItem(atPath: save.path, toPath: "\(folder)/\(clean)")
            return "\(folder)/\(clean)"
        }
    }

    func trash() async {
        guard let save = selected else { return }
        await manage {
            try FileManager.default.trashItem(at: URL(fileURLWithPath: save.path), resultingItemURL: nil)
            return nil
        }
    }

    func reveal() {
        guard let save = selected else { return }
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: save.path)])
    }

    func backupAll() async {
        guard let folder else { return }
        let format = DateFormatter()
        format.dateFormat = "yyyyMMdd_HHmmss"
        let target = NSHomeDirectory() + "/Documents/CyberpunkSaveBackups/" + format.string(from: Date())
        working += 1
        defer { working -= 1 }
        do {
            try await Task.detached {
                try FileManager.default.createDirectory(atPath: (target as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
                try FileManager.default.copyItem(atPath: folder, toPath: target)
            }.value
            message = "All saves were copied to \((target as NSString).abbreviatingWithTildeInPath)."
        } catch { message = error.localizedDescription }
    }

    func create() async {
        guard let source = selection, let folder else { return }
        working += 1
        writing = true
        defer { working -= 1; writing = false }
        do {
            let format = DateFormatter()
            format.dateFormat = "MMdd_HHmmss"
            let target = folder + "/Blackwall_" + format.string(from: Date())
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("blackwall-\(UUID().uuidString).json")
            try JSONSerialization.data(withJSONObject: changes).write(to: file)
            defer { try? FileManager.default.removeItem(at: file) }
            let done = try await Engine.run(Created.self, ["apply", source, target, file.path])
            await reload(select: done.created)
            receipt = Receipt(path: done.created, log: done.log)
        } catch { message = error.localizedDescription }
    }
}
