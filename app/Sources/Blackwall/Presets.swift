import SwiftUI

/// A whole playstyle: attributes, implants by body area and, for netrunners, quickhacks.
struct Build: Identifiable {
    let id, title, detail, icon: String
    /// Body, Reflexes, Technical Ability, Intelligence, Cool. Each build spends 81 points.
    let attributes: [Int]
    let ware: [String: [String]]
    var hacks: [String] = []
}

let builds: [Build] = [
    Build(id: "netrunner", title: "Netrunner", detail: "Fry them through walls", icon: "network", attributes: [13, 13, 20, 20, 15], ware: [
        "SystemReplacementCW": ["Militech Canto Mk.6"], "FrontalCortexCW": ["RAM Upgrade", "Camillo RAM Manager", "Ex-Disk"],
        "CardiovascularSystemCW": ["Second Heart", "Biomonitor", "Feedback Circuit"], "ArmsCW": ["Electrifying Monowire"],
        "IntegumentarySystemCW": ["Subdermal Armor", "Optical Camo", "Nano-plating"], "LegsCW": ["Reinforced Tendons"]],
        hacks: ["Blackwall Gateway", "Synapse Burnout", "Contagion", "Cyberpsychosis", "System Collapse", "Suicide", "Memory Wipe", "Short Circuit"]),
    Build(id: "sandevistan", title: "Sandevistan solo", detail: "Slow time, then strike", icon: "timer", attributes: [15, 20, 20, 6, 20], ware: [
        "SystemReplacementCW": ["Militech \"Apogee\" Sandevistan"], "ArmsCW": ["Thermal Mantis Blades"],
        "NervousSystemCW": ["Kerenzikov", "Reflex Tuner", "NeoFiber"], "FrontalCortexCW": ["Mechatronic Core", "Limbic System Enhancement", "Newton Module"],
        "CardiovascularSystemCW": ["Second Heart", "Blood Pump", "Adrenaline Booster"], "LegsCW": ["Reinforced Tendons"]]),
    Build(id: "tank", title: "Solo tank", detail: "Walk through the gunfire", icon: "shield.fill", attributes: [20, 20, 20, 6, 15], ware: [
        "SystemReplacementCW": ["Militech Berserk"], "ArmsCW": ["Gorilla Arms"],
        "MusculoskeletalSystemCW": ["Titanium Bones", "Dense Marrow", "Epimorphic Skeleton"], "IntegumentarySystemCW": ["Subdermal Armor", "Pain Editor", "Carapace"],
        "CardiovascularSystemCW": ["Second Heart", "Biomonitor", "Heal-On-Kill"], "LegsCW": ["Fortified Ankles"]]),
    Build(id: "tech", title: "Tech engineer", detail: "Charged shots through cover", icon: "wrench.and.screwdriver.fill", attributes: [20, 15, 20, 11, 15], ware: [
        "SystemReplacementCW": ["Chrome Compressor"], "ArmsCW": ["Thermal Projectile Launch System"], "HandsCW": ["Ballistic Coprocessor"],
        "IntegumentarySystemCW": ["Subdermal Armor", "Cellular Adapter", "Grounding Plating"], "MusculoskeletalSystemCW": ["Para Bellum", "Universal Booster"]]),
    Build(id: "katana", title: "Stealth katana", detail: "Unseen, one swing", icon: "eye.slash.fill", attributes: [15, 20, 15, 11, 20], ware: [
        "SystemReplacementCW": ["QianT \"Warp Dancer\" Sandevistan"], "ArmsCW": ["Toxic Mantis Blades"],
        "IntegumentarySystemCW": ["Optical Camo", "Peripheral Inverse", "Chitin"], "NervousSystemCW": ["Kerenzikov", "Atomic Sensors", "Stabber"],
        "LegsCW": ["Lynx Paws"]]),
    Build(id: "smart", title: "Smart gunner", detail: "Bullets find their own way", icon: "scope", attributes: [13, 13, 20, 15, 20], ware: [
        "HandsCW": ["Smart Link"], "NervousSystemCW": ["Kerenzikov", "Deep-field Visual Interface", "Synaptic Accelerator"],
        "FrontalCortexCW": ["Limbic System Enhancement", "COX-2 Cybersomatic Optimizer"], "CardiovascularSystemCW": ["Second Heart", "Blood Pump"],
        "IntegumentarySystemCW": ["Subdermal Armor", "RangeGuard"], "LegsCW": ["Reinforced Tendons"]]),
]

extension Model {
    /// The catalog is ordered by tier within a name, so the last entry of each name is its best version.
    func implants(_ area: String) -> [String: Item] {
        var best: [String: Item] = [:]
        for item in catalog where item.area == area { best[item.name] = item }
        return best
    }

    /// Fills in the controls only; nothing is written until "Create New Save".
    func use(_ build: Build) async {
        await loadCatalog()
        guard let info, !catalog.isEmpty else { return }
        character["Level"] = 60
        character["StreetCred"] = 50
        for (key, value) in zip(["Strength", "Reflexes", "TechnicalAbility", "Intelligence", "Cool"], build.attributes) { character[key] = value }
        ware = [:]
        for body in info.cyberware {
            guard let wanted = build.ware[body.area] else { continue }
            let best = implants(body.area)
            // Keep what is already installed; put the rest in the other slots.
            var missing = wanted.filter { name in !body.slots.contains { $0.name == name } && best[name] != nil }
            for (index, slot) in body.slots.enumerated() where !wanted.contains(slot.name) && !missing.isEmpty {
                ware["\(body.area)|\(index)"] = best[missing.removeFirst()]!.id
            }
        }
        slots = info.slots
        for (index, name) in zip(slots.indices, build.hacks) {
            if let program = info.programs.first(where: { $0.name == name }) { slots[index] = program.id }
        }
        on.insert("capacity")
        message = "\(build.title) is filled in. Check the Character, Cyberware and Cyberdeck pages, then press Create new save."
    }
}

struct BuildPresets: View {
    @EnvironmentObject var model: Model

    var body: some View {
        Card(title: "Playstyle builds") {
            Text("Sets level 60, street cred 50, attributes and implants in one tap. Perks you already own stay as they are.")
                .font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 195), spacing: 10)], spacing: 10) {
                ForEach(Array(builds.enumerated()), id: \.element.id) { index, build in
                    let color = [Theme.red, Theme.orange, Theme.sage, Theme.steel, Theme.cream, Theme.yellow][index % 6]
                    Button { Task { await model.use(build) } } label: {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(String(format: "%02d", index + 1)).font(Theme.wide(12))
                                Spacer()
                                Image(systemName: build.icon).font(.system(size: 18, weight: .bold))
                            }
                            Theme.ink.opacity(0.7).frame(height: 1)
                            Text(build.title.uppercased()).font(Theme.wide(13)).lineLimit(1).minimumScaleFactor(0.7)
                            Text(build.detail).font(.system(size: 11, weight: .medium)).opacity(0.75)
                        }
                        .foregroundStyle(Theme.ink).padding(14).frame(maxWidth: .infinity, alignment: .leading)
                        .background(color, in: Soft(radius: 18)).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
