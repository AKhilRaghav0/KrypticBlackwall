import SwiftUI

private let icons = ["tank": "shield.fill", "regen": "heart.fill", "netrunner": "cpu", "crit": "scope", "stamina": "bolt.fill",
    "reload": "arrow.triangle.2.circlepath", "capacity": "figure.arms.open", "speed": "hare.fill", "carry": "shippingbox.fill", "charge": "arrow.up.to.line",
    "landing": "figure.fall", "perks": "star.fill", "skills": "chart.bar.fill", "iconics": "sparkles", "upgrade": "arrow.up.circle.fill",
    "magazines": "square.stack.3d.up.fill", "materials": "hammer.fill"]

private let columns = [GridItem(.adaptive(minimum: 220), spacing: 10)]

enum Page: String, CaseIterable {
    case overview = "Overview", character = "Character", cyberware = "Cyberware", cyberdeck = "Cyberdeck",
         inventory = "Inventory", world = "World", saves = "Save Manager", settings = "Settings"

    var icon: String {
        switch self {
        case .overview: "gauge.with.needle"
        case .character: "person"
        case .cyberware: "cpu"
        case .cyberdeck: "square.stack.3d.up"
        case .inventory: "shippingbox"
        case .world: "map"
        case .saves: "externaldrive"
        case .settings: "gearshape"
        }
    }
}

/// The window: navigation on the left, the chosen page on the right.
struct Shell: View {
    @EnvironmentObject var model: Model
    @State private var page = Page.overview

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(page: $page)
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        content
                    }
                    .padding(.horizontal, 26).padding(.bottom, 18)
                }
                Footer()
            }
            .background(alignment: .topTrailing) { Hero() }
        }
        .background(Theme.background)
        .ignoresSafeArea()
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(page.rawValue).font(.system(size: 40, weight: .bold))
            if let save = model.selected {
                HStack(spacing: 8) {
                    Text(save.lifePath.isEmpty ? save.name : save.lifePath).foregroundStyle(.secondary)
                    Text("•").foregroundStyle(.secondary)
                    Text("\(save.hours, specifier: "%.1f") hours").foregroundStyle(Theme.cyan)
                }.font(.system(size: 17))
            }
            Capsule().fill(Theme.red).frame(width: 60, height: 3).padding(.top, 2)
        }
        .padding(.top, 52).padding(.bottom, 8)
    }

    @ViewBuilder private var content: some View {
        if page == .saves { SaveManager() }
        else if page == .settings { SettingsPage() }
        else if model.info == nil {
            HStack(spacing: 10) {
                if model.busy { ProgressView().controlSize(.small); Text("Reading save… this takes 10–15 seconds") }
                else { Text("Pick a save from the menu on the left.") }
            }.foregroundStyle(.secondary).panel()
        } else {
            switch page {
            case .overview: OverviewPage()
            case .character: CharacterPage()
            case .cyberware: CyberwarePage()
            case .cyberdeck: CyberdeckPage()
            case .inventory: InventoryPage()
            case .world: WorldPage()
            case .saves, .settings: EmptyView()
            }
        }
    }
}

/// Header art, fading into the background.
private struct Hero: View {
    private static let art = Bundle.main.url(forResource: "banner", withExtension: "jpg").flatMap { NSImage(contentsOf: $0) }
    var body: some View {
        Color.clear.frame(height: 330)
            .overlay(alignment: .topTrailing) {
                if let art = Self.art { Image(nsImage: art).resizable().scaledToFill() }
            }
            .clipped()
            .mask { LinearGradient(colors: [.black, .black, .clear], startPoint: .top, endPoint: .bottom) }
            .allowsHitTesting(false)
    }
}

/// A slashed K, drawn so it stays sharp at any size.
private struct Mark: Shape {
    func path(in r: CGRect) -> Path {
        func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var p = Path()
        for shape in [[(0.30, 0.0), (0.52, 0.0), (0.24, 1.0), (0.02, 1.0)], [(0.72, 0.0), (1.0, 0.0), (0.52, 0.48), (0.38, 0.48)],
                      [(0.40, 0.52), (0.58, 0.52), (0.84, 1.0), (0.60, 1.0)]] {
            p.move(to: at(shape[0].0, shape[0].1))
            for point in shape.dropFirst() { p.addLine(to: at(point.0, point.1)) }
            p.closeSubpath()
        }
        return p
    }
}

private struct Sidebar: View {
    @EnvironmentObject var model: Model
    @Binding var page: Page
    @State private var picking = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Mark().fill(LinearGradient(colors: [Theme.orange, Theme.red], startPoint: .top, endPoint: .bottom)).frame(width: 40, height: 42)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Kryptic\nBlackwall").font(.system(size: 19, weight: .bold)).lineSpacing(-2)
                    Text("Cyberpunk 2077 Save Editor").font(.system(size: 10)).foregroundStyle(.secondary)
                }
            }
            .padding(.top, 46).padding(.bottom, 16)

            Button { picking = true } label: {
                HStack(spacing: 10) {
                    if let save = model.selected { SaveRow(save: save) } else { Text("No save selected").foregroundStyle(.secondary) }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                }
                .padding(8).background(Theme.red.opacity(0.12), in: Soft(radius: 11))
                .overlay(Soft(radius: 11).stroke(Theme.red.opacity(0.8), lineWidth: 1))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $picking, arrowEdge: .trailing) {
                SaveList { picking = false }.frame(width: 280, height: 440).background(Theme.panel)
            }
            .padding(.bottom, 14)

            ForEach([Page.overview, .character, .cyberware, .cyberdeck, .inventory, .world], id: \.self) { item($0) }
            Divider().padding(.vertical, 8)
            item(.saves)
            Spacer()
            item(.settings)
        }
        .padding(.horizontal, 14).padding(.bottom, 14)
        .frame(width: 250)
        .background(LinearGradient(colors: [Color(red: 0.19, green: 0.05, blue: 0.08), Color(red: 0.08, green: 0.04, blue: 0.05)], startPoint: .top, endPoint: .bottom))
        .overlay(alignment: .trailing) { Theme.line.frame(width: 1) }
    }

    private func item(_ target: Page) -> some View {
        Button { page = target } label: {
            HStack(spacing: 14) {
                Image(systemName: target.icon).font(.system(size: 16)).frame(width: 24)
                Text(target.rawValue).font(.system(size: 14, weight: page == target ? .semibold : .regular))
                Spacer()
            }
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(page == target ? Theme.red.opacity(0.28) : .clear, in: Soft())
            .overlay(Soft().stroke(page == target ? Theme.red.opacity(0.55) : .clear, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(page == target ? .isSelected : [])
    }
}

struct SaveRow: View {
    let save: Save
    var body: some View {
        HStack(spacing: 10) {
            Thumbnail(path: save.screenshot).frame(width: 66, height: 42).clipShape(Soft(radius: 6))
            VStack(alignment: .leading, spacing: 2) {
                Text(save.name).font(Theme.hud(13)).lineLimit(1)
                Text("LVL \(save.level) • \(save.hours, specifier: "%.1f") h").font(.caption).foregroundStyle(Theme.cyan)
                Text(save.modified).font(.caption2).foregroundStyle(.secondary)
            }
        }
    }
}

struct SaveList: View {
    @EnvironmentObject var model: Model
    var picked: () -> Void = {}
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 4) {
                ForEach(model.saves) { save in
                    let selected = model.selection == save.path
                    Button { model.selection = save.path; picked() } label: {
                        HStack { SaveRow(save: save); Spacer(minLength: 0) }
                            .padding(8).background(selected ? Theme.red.opacity(0.25) : Color.white.opacity(0.03), in: Soft())
                            .overlay(Soft().stroke(selected ? Theme.red : .clear, lineWidth: 1))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }.padding(8)
        }
    }
}

private struct Footer: View {
    @EnvironmentObject var model: Model
    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "checkmark.shield").font(.title2).foregroundStyle(Theme.red)
            Text("Original save protected").font(Theme.hud(14)).fixedSize()
            Theme.line.frame(width: 1, height: 28)
            Text(model.changeCount == 0 ? "No changes yet. Your existing saves are never edited."
                 : "\(model.changeCount) change\(model.changeCount == 1 ? "" : "s") ready to write to a new save.")
                .font(.callout).foregroundStyle(model.changeCount == 0 ? Color.secondary : Theme.cyan).lineLimit(2)
            Spacer()
            if model.busy { ProgressView().controlSize(.small) }
            Button("Revert") { Task { await model.load() } }.buttonStyle(NeonButton(color: .quiet))
            Button { Task { await model.create() } } label: { Label("Create new save", systemImage: "plus") }
                .buttonStyle(NeonButton()).disabled(model.busy || model.changes.isEmpty)
        }
        .panel(14)
        .padding(.horizontal, 26).padding(.bottom, 18).padding(.top, 8)
    }
}

struct OverviewPage: View {
    @EnvironmentObject var model: Model

    var body: some View {
        HStack(spacing: 10) {
            Text("Presets").foregroundStyle(.secondary)
            Button("God mode") { model.preset(health: 100000, ram: 100, armor: 5000, boosts: ["tank", "regen", "netrunner", "crit", "stamina", "reload", "carry"]) }
                .buttonStyle(NeonButton())
            Button("Balanced") { model.preset(health: 5000, ram: 30, armor: 1000, boosts: ["regen", "reload", "carry"]) }
                .buttonStyle(NeonButton(color: Theme.red.opacity(0.35)))
            Button("No boosts") { model.preset(health: 0, ram: 0, armor: 0, boosts: []) }.buttonStyle(NeonButton(color: .quiet))
        }
        BuildPresets()
        Card(title: "Stats · bonus added to V") {
            Amount(title: "Health", value: $model.health, range: 0...100000, step: 500, color: Theme.red)
            Amount(title: "RAM", value: $model.ram, range: 0...200, step: 1, color: Theme.cyan)
            Amount(title: "Armor", value: $model.armor, range: 0...10000, step: 100, color: Theme.yellow)
        }
        Card(title: "Boosts") {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(boosts) { b in Tile(title: b.title, detail: b.detail, icon: icons[b.id] ?? "circle", isOn: member($model.on, b.id)) }
            }
        }
        Card(title: "Do once") {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(actions.filter { icons[$0.key] != nil }, id: \.key) { a in
                    Tile(title: a.title, icon: icons[a.key] ?? "circle", isOn: member($model.chosenActions, a.key))
                }
            }
        }
    }
}

struct CharacterPage: View {
    @EnvironmentObject var model: Model

    var body: some View {
        HStack(spacing: 16) {
            headline("Level", "Level", 1...60, "chevron.up.2")
            headline("Street Cred", "StreetCred", 1...50, "star")
        }
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 10) {
                    Capsule().fill(Theme.red).frame(width: 4, height: 18)
                    Text("Attributes").font(Theme.hud(17, .bold))
                    Spacer()
                    Button { for key in ["Strength", "Reflexes", "TechnicalAbility", "Intelligence", "Cool"] { model.character[key] = model.info?.character[key] } }
                        label: { Label("Reset all", systemImage: "arrow.counterclockwise") }.buttonStyle(NeonButton(color: .quiet))
                }.padding(.bottom, 8)
                attribute("Body", "Strength", "figure.strengthtraining.traditional")
                attribute("Reflexes", "Reflexes", "chevron.right.2")
                attribute("Technical Ability", "TechnicalAbility", "wrench")
                attribute("Intelligence", "Intelligence", "brain")
                attribute("Cool", "Cool", "eyeglasses")
            }.panel()
            VStack(spacing: 16) {
                point("Attribute points", "points:Attribute", "plus.circle")
                Divider()
                point("Perk points", "points:Primary", "sparkle")
                Divider()
                point("Relic points", "points:Espionage", "diamond")
                Divider()
                field("Money (eddies)", "eurosign.circle", Theme.yellow) {
                    TextField("Eddies", text: $model.money).labelsHidden().modifier(HudField(color: Theme.yellow))
                }
                Button("Max money") { model.money = String(Int32.max) }.buttonStyle(NeonButton(color: .quiet))
            }.panel().frame(width: 270)
        }
    }

    private func value(_ key: String, _ range: ClosedRange<Double>) -> Binding<Double> {
        Binding(get: { Double(model.character[key] ?? 0) }, set: { model.character[key] = Int(min(max($0, range.lowerBound), range.upperBound)) })
    }

    @ViewBuilder private func headline(_ title: String, _ key: String, _ range: ClosedRange<Double>, _ icon: String) -> some View {
        if model.character[key] != nil {
            HStack(spacing: 16) {
                Image(systemName: icon).font(.system(size: 30, weight: .medium)).foregroundStyle(Theme.red).frame(width: 40)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(.system(size: 13))
                    TextField(title, value: value(key, range), format: .number).labelsHidden().textFieldStyle(.plain)
                        .font(.system(size: 34, weight: .bold)).frame(width: 60)
                }
                SegmentBar(value: value(key, range), range: range, step: 1, color: Theme.red, label: title)
            }.panel()
        }
    }

    @ViewBuilder private func attribute(_ title: String, _ key: String, _ icon: String) -> some View {
        if model.character[key] != nil {
            Theme.line.frame(height: 1)
            HStack(spacing: 12) {
                Image(systemName: icon).foregroundStyle(Theme.red).frame(width: 22)
                Text(title).font(.system(size: 13)).frame(width: 112, alignment: .leading)
                SegmentBar(value: value(key, 3...20), range: 0...20, step: 1, color: Theme.red, label: title)
                TextField(title, value: value(key, 3...20), format: .number).labelsHidden().modifier(HudField(color: Theme.red)).frame(width: 52)
                HStack(spacing: 0) {
                    step("minus", "Lower \(title)") { value(key, 3...20).wrappedValue -= 1 }
                    Theme.line.frame(width: 1, height: 18)
                    step("plus", "Raise \(title)") { value(key, 3...20).wrappedValue += 1 }
                }
                .background(Color.quiet, in: Soft(radius: 8))
            }.padding(.vertical, 5)
        }
    }

    private func step(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Image(systemName: icon).frame(width: 32, height: 28).contentShape(Rectangle()) }
            .buttonStyle(.plain).accessibilityLabel(label)
    }

    @ViewBuilder private func point(_ title: String, _ key: String, _ icon: String) -> some View {
        if model.character[key] != nil {
            field(title, icon, Theme.red) {
                TextField(title, value: value(key, 0...999), format: .number).labelsHidden().modifier(HudField(color: Theme.red))
            }
        }
    }

    private func field(_ title: String, _ icon: String, _ color: Color, @ViewBuilder input: () -> some View) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.title2).foregroundStyle(color).frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 12))
                input()
            }
        }
    }
}

struct CyberdeckPage: View {
    @EnvironmentObject var model: Model

    var body: some View {
        Card(title: model.info?.deck ?? "No cyberdeck equipped") {
            if model.slots.isEmpty { Text("This operating system has no quickhack slots.").foregroundStyle(.secondary) }
            LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                ForEach(model.slots.indices, id: \.self) { index in
                    HudPicker(title: "Slot \(index + 1)", options: options(for: index),
                              selection: Binding(get: { model.slots[safe: index] ?? "0" }, set: { model.slots[index] = $0 }))
                }
            }
        }
    }

    private func options(for index: Int) -> [(id: String, name: String)] {
        var list = (model.info?.programs ?? []).map { (id: $0.id, name: $0.name) }
        if let current = model.info?.slots[safe: index], !list.contains(where: { $0.id == current }) {
            list.append((id: current, name: current == "0" ? "Empty" : "Current program"))
        }
        return list
    }
}

struct InventoryPage: View {
    @State private var tab = "Carried"

    var body: some View {
        Picker("Section", selection: $tab) {
            ForEach(["Carried", "Stash", "Add items"], id: \.self) { Text($0) }
        }
        .pickerStyle(.segmented).labelsHidden().frame(width: 320)
        switch tab {
        case "Stash": StashPage()
        case "Add items": ItemsPage()
        default: BackpackPage()
        }
    }
}

struct SaveManager: View {
    @EnvironmentObject var model: Model
    @State private var renaming = false
    @State private var trashing = false
    @State private var newName = ""

    var body: some View {
        HStack(spacing: 8) {
            Button("Duplicate") { Task { await model.duplicate() } }
            Button("Rename") { newName = model.selected?.name ?? ""; renaming = true }
            Button("Show in Finder") { model.reveal() }
            Button("Back up all") { Task { await model.backupAll() } }
            Spacer()
            Button("Move to Trash") { trashing = true }
        }
        .buttonStyle(NeonButton(color: .quiet))
        .disabled(model.busy || model.selected == nil)
        .alert("Rename save", isPresented: $renaming) {
            TextField("Folder name", text: $newName)
            Button("Rename") { Task { await model.rename(to: newName) } }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Move “\(model.selected?.name ?? "")” to the Trash?", isPresented: $trashing) {
            Button("Move to Trash", role: .destructive) { Task { await model.trash() } }
        } message: { Text("You can restore it from the Trash. Steam Cloud may also remove its copy.") }

        LazyVGrid(columns: [GridItem(.adaptive(minimum: 260), spacing: 10)], spacing: 10) {
            ForEach(model.saves) { save in
                let selected = model.selection == save.path
                Button { model.selection = save.path } label: {
                    HStack { SaveRow(save: save); Spacer(minLength: 0) }
                        .padding(10).background(selected ? Theme.red.opacity(0.25) : Theme.panel.opacity(0.82), in: Soft(radius: 12))
                        .overlay(Soft(radius: 12).stroke(selected ? Theme.red : Theme.line, lineWidth: 1))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

struct SettingsPage: View {
    @EnvironmentObject var model: Model

    var body: some View {
        Card(title: "Saves folder") {
            Text(model.folder ?? "Not chosen").font(.system(.callout, design: .monospaced)).foregroundStyle(.secondary).textSelection(.enabled)
            HStack {
                Button("Choose folder") { Task { await model.chooseFolder() } }.buttonStyle(NeonButton())
                Button("Refresh") { Task { await model.reload() } }.buttonStyle(NeonButton(color: .quiet))
            }
        }
        Card(title: "About") {
            Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")")
            Link("Source code and releases on GitHub", destination: URL(string: "https://github.com/AKhilRaghav0/KrypticBlackwall")!)
            Text("Unofficial fan tool, GPL-3.0. Not affiliated with CD PROJEKT RED.").font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// A checkbox-like binding for one entry of a set.
@MainActor func member(_ set: Binding<Set<String>>, _ key: String) -> Binding<Bool> {
    Binding(get: { set.wrappedValue.contains(key) }, set: { if $0 { set.wrappedValue.insert(key) } else { set.wrappedValue.remove(key) } })
}

struct Amount: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let color: Color
    var body: some View {
        HStack(spacing: 12) {
            Text(title).font(Theme.hud(13)).lineLimit(1).frame(width: 96, alignment: .leading)
            SegmentBar(value: $value, range: range, step: step, color: color, label: title)
            TextField(title, value: $value, format: .number).labelsHidden().modifier(HudField(color: color)).frame(width: 96)
        }
    }
}

extension Array { subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil } }

struct Thumbnail: View {
    let path: String?
    var body: some View {
        if let path, let image = NSImage(contentsOfFile: path) { Image(nsImage: image).resizable().scaledToFill() }
        else { Rectangle().fill(.quaternary) }
    }
}
