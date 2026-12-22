import SwiftUI

struct CharacterPage: View {
    @EnvironmentObject var model: Model

    var body: some View {
        Card(title: "Level and street cred") {
            row("Level", "Level", 1...60, Theme.yellow)
            row("Street cred", "StreetCred", 1...50, Theme.yellow)
        }
        Card(title: "Attributes") {
            row("Body", "Strength", 3...20, Theme.red)
            row("Reflexes", "Reflexes", 3...20, Theme.red)
            row("Tech", "TechnicalAbility", 3...20, Theme.red)
            row("Intelligence", "Intelligence", 3...20, Theme.red)
            row("Cool", "Cool", 3...20, Theme.red)
        }
        Card(title: "Unspent points") {
            row("Attribute", "points:Attribute", 0...100, Theme.cyan)
            row("Perk", "points:Primary", 0...100, Theme.cyan)
            row("Relic", "points:Espionage", 0...30, Theme.cyan)
        }
    }

    @ViewBuilder private func row(_ title: String, _ key: String, _ range: ClosedRange<Double>, _ color: Color) -> some View {
        if model.character[key] != nil {
            Amount(title: title, value: Binding(get: { Double(model.character[key] ?? 0) }, set: { model.character[key] = Int($0) }),
                   range: range, step: 1, color: color)
        }
    }
}

private let categories = ["Weapon", "Cyberware", "Clothing", "Consumable", "Gadget", "WeaponMod", "Part", "General"]
private let categoryNames = ["WeaponMod": "Mods", "Part": "Quickhacks & parts", "General": "Materials & misc", "Consumable": "Consumables",
                             "Weapon": "Weapons", "Gadget": "Gadgets"]

struct ItemsPage: View {
    @EnvironmentObject var model: Model
    @State private var search = ""
    @State private var category = "Weapon"

    private var matches: [Item] {
        model.catalog.filter { $0.type == category && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)) }
    }

    var body: some View {
        if !model.cart.isEmpty {
            Card(title: "To add · \(model.cart.count)") {
                ForEach(model.cart.keys.sorted { $0.name < $1.name }) { item in
                    HStack {
                        Text(item.name.uppercased()).font(Theme.hud(14, .heavy))
                        Text(item.quality).font(.caption2).foregroundStyle(.secondary)
                        Spacer()
                        TextField("Quantity", value: Binding(get: { model.cart[item] ?? 1 }, set: { model.cart[item] = max(1, $0) }), format: .number)
                            .labelsHidden().modifier(HudField()).frame(width: 80)
                        Button("✕") { model.cart[item] = nil }.buttonStyle(NeonButton(color: .gray.opacity(0.4)))
                            .accessibilityLabel("Remove \(item.name)")
                    }
                }
            }
        }
        Card(title: "Item spawner") {
            TextField("Search items…", text: $search).textFieldStyle(.plain).font(Theme.hud(16))
                .padding(10).background(Color.white.opacity(0.06), in: Cut()).overlay(Cut().stroke(Theme.cyan.opacity(0.4)))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 6)], spacing: 6) {
                ForEach(categories, id: \.self) { name in
                    Button((categoryNames[name] ?? name).uppercased()) { category = name }
                        .buttonStyle(NeonButton(color: category == name ? Theme.red : .white.opacity(0.1)))
                }
            }
            if model.catalog.isEmpty { ProgressView("Loading item list…") }
            let found = matches
            LazyVStack(spacing: 4) {
                ForEach(found.prefix(150)) { item in
                    HStack {
                        Text(item.name).font(Theme.hud(14, .semibold))
                        Spacer()
                        Text(item.quality.uppercased()).font(Theme.hud(11)).foregroundStyle(Theme.yellow)
                        Button("ADD") { model.cart[item, default: 0] += 1 }.buttonStyle(NeonButton(color: Theme.cyan.opacity(0.35)))
                            .accessibilityLabel("Add \(item.name) \(item.quality)")
                    }
                    .padding(.horizontal, 10).padding(.vertical, 2).background(Color.white.opacity(0.03), in: Cut())
                }
            }
            if found.count > 150 {
                Text("Showing 150 of \(found.count). Type to narrow it down.").font(.caption).foregroundStyle(.secondary)
            }
        }
        .task { await model.loadCatalog() }
    }
}

private let areaNames = [("SystemReplacementCW", "Operating system (cyberdeck)"), ("FrontalCortexCW", "Frontal cortex"), ("EyesCW", "Eyes"),
    ("ArmsCW", "Arms"), ("HandsCW", "Hands"), ("MusculoskeletalSystemCW", "Skeleton"), ("NervousSystemCW", "Nervous system"),
    ("CardiovascularSystemCW", "Circulatory system"), ("ImmuneSystemCW", "Immune system"), ("IntegumentarySystemCW", "Skin"), ("LegsCW", "Legs")]
private let tierNames = ["Common": "T1", "CommonPlus": "T1+", "Uncommon": "T2", "UncommonPlus": "T2+", "Rare": "T3", "RarePlus": "T3+",
    "Epic": "T4", "EpicPlus": "T4+", "Legendary": "T5", "LegendaryPlus": "T5+", "LegendaryPlusPlus": "T5++"]

struct CyberwarePage: View {
    @EnvironmentObject var model: Model

    var body: some View {
        Text("Pick a new implant for any slot. It is added at its best tier. If its effect does not show in game, take it out and put it back at a ripperdoc.")
            .font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
        if model.catalog.isEmpty { ProgressView("Loading implants…").task { await model.loadCatalog() } }
        ForEach(areaNames, id: \.0) { area, title in
            if let body = model.info?.cyberware.first(where: { $0.area == area }), !model.catalog.isEmpty {
                let choices = options(area)
                Card(title: title) {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 195), spacing: 10)], spacing: 10) {
                        ForEach(body.slots.indices, id: \.self) { index in
                            picker(area: area, index: index, current: body.slots[index], choices: choices)
                        }
                    }
                }
            }
        }
    }

    /// The catalog is ordered by tier within a name, so the last entry of each name is its best version.
    private func options(_ area: String) -> [(id: String, name: String)] {
        var best: [String: Item] = [:]
        for item in model.catalog where item.area == area { best[item.name] = item }
        return best.values.sorted { $0.name < $1.name }.map { (id: $0.id, name: "\($0.name) \(tierNames[$0.quality] ?? "")") }
    }

    private func picker(area: String, index: Int, current: Installed, choices: [(id: String, name: String)]) -> some View {
        let key = "\(area)|\(index)"
        let now = (id: "now", name: current.name.isEmpty ? "Empty" : current.name)
        return HudPicker(title: "SLOT \(index + 1)\(model.ware[key] == nil ? "" : " · CHANGED")", options: [now] + choices,
                         selection: Binding(get: { model.ware[key] ?? "now" }, set: { model.ware[key] = $0 == "now" ? nil : $0 }))
    }
}
