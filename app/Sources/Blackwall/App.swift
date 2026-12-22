import SwiftUI

@main struct BlackwallApp: App {
    @StateObject private var model = Model()
    var body: some Scene {
        Window("Blackwall", id: "main") {
            ContentView().environmentObject(model).frame(minWidth: 860, minHeight: 620)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var model: Model

    var body: some View {
        NavigationSplitView {
            List(model.saves, selection: $model.selection) { save in
                HStack {
                    Thumbnail(path: save.screenshot).frame(width: 72, height: 42).clipShape(RoundedRectangle(cornerRadius: 4))
                    VStack(alignment: .leading) {
                        Text(save.name).lineLimit(1)
                        Text("Lvl \(save.level) · \(save.hours, specifier: "%.1f") h · \(save.modified)").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }.tag(save.path)
            }
            .navigationSplitViewColumnWidth(min: 260, ideal: 300)
            .toolbar { Button { Task { await model.reload() } } label: { Label("Refresh", systemImage: "arrow.clockwise") } }
        } detail: {
            if model.info != nil { Editor() }
            else if model.busy { ProgressView("Reading save…") }
            else { Text("Pick a save").foregroundStyle(.secondary) }
        }
        .task { await model.reload() }
        .onChange(of: model.selection) { Task { await model.load() } }
        .alert("Blackwall", isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            Button("OK") {}
        } message: { Text(model.message ?? "") }
    }
}

struct Thumbnail: View {
    let path: String?
    var body: some View {
        if let path, let image = NSImage(contentsOfFile: path) { Image(nsImage: image).resizable().scaledToFill() }
        else { Rectangle().fill(.quaternary) }
    }
}

struct Editor: View {
    @EnvironmentObject var model: Model

    var body: some View {
        Form {
            Section("Stats (bonus added to V, 0 = off)") {
                Amount(title: "Health", value: $model.health, range: 0...100000, step: 500)
                Amount(title: "RAM", value: $model.ram, range: 0...200, step: 1)
                Amount(title: "Armor", value: $model.armor, range: 0...10000, step: 100)
                TextField("Money", text: $model.money)
            }
            Section("Boosts") {
                ForEach(boosts) { boost in
                    Toggle(isOn: member($model.on, boost.id)) {
                        Text(boost.title)
                        Text(boost.detail).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            Section("Do once") {
                ForEach(actions, id: \.key) { Toggle($0.title, isOn: member($model.chosenActions, $0.key)) }
            }
            Section("Cyberdeck · \(model.info?.deck ?? "none equipped")") {
                ForEach(model.slots.indices, id: \.self) { index in
                    Picker("Slot \(index + 1)", selection: Binding(get: { model.slots[index] }, set: { model.slots[index] = $0 })) {
                        ForEach(model.info?.programs ?? []) { Text($0.name).tag($0.id) }
                        if let current = model.info?.slots[safe: index], !(model.info?.programs.contains { $0.id == current } ?? false) {
                            Text(current == "0" ? "Empty" : "Current program").tag(current)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .safeAreaInset(edge: .bottom) {
            HStack {
                Text("Always writes a new save. Load it from the game's Load menu.").font(.caption).foregroundStyle(.secondary)
                Spacer()
                if model.busy { ProgressView().controlSize(.small) }
                Button("Revert") { Task { await model.load() } }
                Button("Create New Save") { Task { await model.create() } }
                    .buttonStyle(.borderedProminent).disabled(model.busy || model.changes.isEmpty)
            }.padding(12).background(.bar)
        }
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
    var body: some View {
        LabeledContent(title) {
            Slider(value: Binding(get: { min(value, range.upperBound) }, set: { value = ($0 / step).rounded() * step }), in: range)
            TextField(title, value: $value, format: .number).labelsHidden().frame(width: 80)
        }
    }
}

extension Array { subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil } }
