import SwiftUI

private let icons = ["tank": "shield.fill", "regen": "heart.fill", "netrunner": "cpu", "crit": "scope", "stamina": "bolt.fill",
    "reload": "arrow.triangle.2.circlepath", "capacity": "figure.arms.open", "speed": "hare.fill", "carry": "shippingbox.fill", "charge": "arrow.up.to.line",
    "landing": "figure.fall", "perks": "star.fill", "skills": "chart.bar.fill", "iconics": "sparkles", "upgrade": "arrow.up.circle.fill",
    "magazines": "square.stack.3d.up.fill", "materials": "hammer.fill", "vehicles": "car.fill", "fastTravel": "map.fill"]

private let columns = [GridItem(.adaptive(minimum: 195), spacing: 10)]

struct SaveRow: View {
    let save: Save
    var body: some View {
        HStack(spacing: 10) {
            Thumbnail(path: save.screenshot).frame(width: 76, height: 44).clipShape(Cut(size: 7))
            VStack(alignment: .leading, spacing: 2) {
                Text(save.name.uppercased()).font(Theme.hud(14, .heavy)).lineLimit(1)
                Text("LVL \(save.level) · \(save.hours, specifier: "%.1f") h").font(.system(.caption2, design: .monospaced)).foregroundStyle(Theme.cyan)
                Text(save.modified).font(.caption2).foregroundStyle(.secondary)
            }
        }.padding(.vertical, 3)
    }
}

enum Page: String, CaseIterable { case build = "BUILD", character = "CHARACTER", body = "CYBERWARE", items = "ITEMS", stuff = "MY STUFF", world = "WORLD", deck = "CYBERDECK" }

struct Editor: View {
    @EnvironmentObject var model: Model
    @State private var page = Page.build
    @State private var renaming = false
    @State private var trashing = false
    @State private var newName = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Banner(title: "KRYPTIC BLACKWALL", subtitle: subtitle)
                VStack(spacing: 14) {
                    saveTools
                    tabs
                    switch page {
                    case .build:
                        presets
                        BuildPresets()
                        stats
                        Card(title: "Boosts") {
                            LazyVGrid(columns: columns, spacing: 10) {
                                ForEach(boosts) { b in Tile(title: b.title, detail: b.detail, icon: icons[b.id] ?? "circle", isOn: member($model.on, b.id)) }
                            }
                        }
                        Card(title: "Do once") {
                            LazyVGrid(columns: columns, spacing: 10) {
                                ForEach(actions, id: \.key) { a in Tile(title: a.title, icon: icons[a.key] ?? "circle", isOn: member($model.chosenActions, a.key)) }
                            }
                        }
                    case .character:
                        CharacterPage()
                        Relationships()
                    case .body: CyberwarePage()
                    case .items: ItemsPage()
                    case .stuff: BackpackPage()
                    case .world: WorldPage()
                    case .deck: deck
                    }
                }.padding(18)
            }
        }
        .alert("Rename save", isPresented: $renaming) {
            TextField("Folder name", text: $newName)
            Button("Rename") { Task { await model.rename(to: newName) } }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Move “\(model.selected?.name ?? "")” to the Trash?", isPresented: $trashing) {
            Button("Move to Trash", role: .destructive) { Task { await model.trash() } }
        } message: { Text("You can restore it from the Trash. Steam Cloud may also remove its copy.") }
        .background { ZStack { Theme.background; Scanlines() } }
        .safeAreaInset(edge: .bottom) { footer }
    }

    private var subtitle: String {
        let save = model.saves.first { $0.path == model.selection }
        return save.map { "\($0.name)  //  LVL \($0.level)  //  CRED \($0.streetCred)" } ?? "NIGHT CITY"
    }

    private var saveTools: some View {
        HStack(spacing: 8) {
            Button("DUPLICATE") { Task { await model.duplicate() } }
            Button("RENAME") { newName = model.selected?.name ?? ""; renaming = true }
            Button("SHOW IN FINDER") { model.reveal() }
            Button("BACKUP ALL") { Task { await model.backupAll() } }
            Spacer()
            Button("TRASH") { trashing = true }
        }
        .buttonStyle(NeonButton(color: .white.opacity(0.12)))
        .disabled(model.busy)
    }

    private var tabs: some View {
        HStack(spacing: 4) {
            ForEach(Page.allCases, id: \.self) { p in
                Button { page = p } label: {
                    Text(p.rawValue).font(Theme.hud(13, .heavy)).tracking(0.5).lineLimit(1).frame(maxWidth: .infinity).padding(.vertical, 8)
                        .foregroundStyle(page == p ? Color.black : .white)
                        .background(page == p ? Theme.cyan : Color.white.opacity(0.06), in: Cut())
                        .contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityAddTraits(page == p ? .isSelected : [])
            }
        }
    }

    private var presets: some View {
        HStack(spacing: 10) {
            Text("PRESETS").font(.system(.caption, design: .monospaced).weight(.bold)).foregroundStyle(.secondary)
            Button("GOD MODE") { model.preset(health: 100000, ram: 100, armor: 5000, boosts: ["tank", "regen", "netrunner", "crit", "stamina", "reload", "carry"]) }
                .buttonStyle(NeonButton())
            Button("BALANCED") { model.preset(health: 5000, ram: 30, armor: 1000, boosts: ["regen", "reload", "carry"]) }
                .buttonStyle(NeonButton(color: Theme.cyan.opacity(0.45)))
            Button("NO BOOSTS") { model.preset(health: 0, ram: 0, armor: 0, boosts: []) }
                .buttonStyle(NeonButton(color: .gray.opacity(0.5)))
            Spacer()
        }
    }

    private var stats: some View {
        Card(title: "Stats · bonus added to V") {
            Amount(title: "Health", value: $model.health, range: 0...100000, step: 500, color: Theme.red)
            Amount(title: "RAM", value: $model.ram, range: 0...200, step: 1, color: Theme.cyan)
            Amount(title: "Armor", value: $model.armor, range: 0...10000, step: 100, color: Theme.yellow)
            HStack(spacing: 10) {
                Text("EDDIES").font(Theme.hud(14, .heavy)).frame(width: 96, alignment: .leading)
                Text("€$").font(Theme.hud(18, .heavy)).foregroundStyle(Theme.yellow)
                TextField("Eddies", text: $model.money).labelsHidden().modifier(HudField(color: Theme.yellow)).frame(maxWidth: 190)
                Button("MAX") { model.money = String(Int32.max) }.buttonStyle(NeonButton(color: Theme.yellow.opacity(0.35)))
                Spacer()
            }
        }
    }

    private var deck: some View {
        Card(title: "Cyberdeck · \(model.info?.deck ?? "none equipped")") {
            LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                ForEach(model.slots.indices, id: \.self) { index in
                    HudPicker(title: "SLOT \(index + 1)", options: options(for: index),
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

    private var footer: some View {
        HStack(spacing: 12) {
            Text(model.changeCount == 0 ? "No changes yet" : "\(model.changeCount) change\(model.changeCount == 1 ? "" : "s") ready")
                .font(.system(.callout, design: .monospaced)).foregroundStyle(model.changeCount == 0 ? Color.secondary : Theme.cyan)
            Text("Your existing saves are never edited.").font(.caption).foregroundStyle(.secondary)
            Spacer()
            if model.busy { ProgressView().controlSize(.small) }
            Button("REVERT") { Task { await model.load() } }.buttonStyle(NeonButton(color: .gray.opacity(0.4)))
            Button("CREATE NEW SAVE") { Task { await model.create() } }
                .buttonStyle(NeonButton()).disabled(model.busy || model.changes.isEmpty)
        }
        .padding(12).background(Theme.panel)
        .overlay(alignment: .top) { Theme.red.opacity(0.5).frame(height: 1) }
    }

    private func member(_ set: Binding<Set<String>>, _ key: String) -> Binding<Bool> {
        Binding(get: { set.wrappedValue.contains(key) }, set: { if $0 { set.wrappedValue.insert(key) } else { set.wrappedValue.remove(key) } })
    }
}

struct Amount: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let color: Color
    var body: some View {
        HStack(spacing: 12) {
            Text(title.uppercased()).font(Theme.hud(14, .heavy)).lineLimit(1).frame(width: 96, alignment: .leading)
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
