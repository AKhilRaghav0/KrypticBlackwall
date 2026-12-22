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
    @Published private var working = 0
    var busy: Bool { working > 0 }
    @Published var message: String?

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
        return result
    }

    /// One-tap setups. They only fill in the controls; nothing is written until "Create New Save".
    func preset(health: Double, ram: Double, armor: Double, boosts wanted: Set<String>) {
        self.health = health
        self.ram = ram
        self.armor = armor
        on = wanted
    }

    var changeCount: Int {
        guard let info else { return 0 }
        let numbers = [("Health", health), ("Memory", ram), ("Armor", armor)].filter { abs($0.1 - (info.stats[$0.0] ?? 0)) > 0.5 }.count
        let toggled = boosts.filter { $0.isOn(info.stats) != on.contains($0.id) }.count
        let deck = zip(slots, info.slots).filter { $0 != $1 }.count
        let cash = (UInt32(money).map { $0 != info.money } ?? false) ? 1 : 0
        return numbers + toggled + deck + cash + chosenActions.count
    }

    func create() async {
        guard let source = selection, let folder else { return }
        working += 1
        defer { working -= 1 }
        do {
            let format = DateFormatter()
            format.dateFormat = "MMdd_HHmmss"
            let target = folder + "/Blackwall_" + format.string(from: Date())
            let file = FileManager.default.temporaryDirectory.appendingPathComponent("blackwall-\(UUID().uuidString).json")
            try JSONSerialization.data(withJSONObject: changes).write(to: file)
            defer { try? FileManager.default.removeItem(at: file) }
            let done = try await Engine.run(Created.self, ["apply", source, target, file.path])
            await reload(select: done.created)
            message = "Created \((done.created as NSString).lastPathComponent). Your other saves were not changed.\n\n" + done.log.prefix(14).joined(separator: "\n")
        } catch { message = error.localizedDescription }
    }
}
