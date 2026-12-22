import SwiftUI

/// The clock, V's look and the stash.
struct WorldPage: View {
    @EnvironmentObject var model: Model

    private var clock: String {
        guard let seconds = model.info?.clock, seconds >= 0 else { return "unknown" }
        return String(format: "%02d:%02d", seconds / 3600, seconds % 3600 / 60)
    }

    var body: some View {
        Card(title: "Time of day") {
            Text("The clock only moves forward, to the next time it shows that hour.").font(.caption).foregroundStyle(.secondary)
            HudPicker(title: "GAME CLOCK", options: [(id: "", name: "Keep \(clock)")] + (0..<24).map { (id: String($0), name: String(format: "%02d:00", $0)) },
                      selection: $model.hour)
        }
        Card(title: "V's look · experimental") {
            Text("Copy face, hair and body from another of your saves. Both must use the same body type.").font(.caption).foregroundStyle(.secondary)
            HudPicker(title: "COPY LOOK FROM", options: [(id: "", name: "Keep this look")]
                        + model.saves.filter { $0.path != model.selection }.map { (id: $0.path, name: "\($0.name) · Lv \($0.level)") },
                      selection: $model.look)
        }
        Card(title: "Unlock") {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                Tile(title: "All vehicles", icon: "car.fill", isOn: member($model.chosenActions, "vehicles"))
                Tile(title: "Fast travel points", icon: "map.fill", isOn: member($model.chosenActions, "fastTravel"))
            }
        }
        Relationships()
    }
}

struct StashPage: View {
    @EnvironmentObject var model: Model
    @State private var search = ""

    var body: some View {
        let items = (model.info?.stash ?? []).filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }
        Card(title: "Stash · \(model.info?.stash.count ?? 0) items") {
            TextField("Search the stash…", text: $search).textFieldStyle(.plain).font(Theme.hud(14)).padding(10)
                .background(Color.white.opacity(0.06))
            LazyVStack(spacing: 4) {
                ForEach(items) { item in
                    HStack(spacing: 8) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.name).font(Theme.hud(14)).lineLimit(1)
                            Text(item.quantity > 1 ? "\(item.type) · \(item.quantity)" : item.type).font(.caption2).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 4)
                        Button(model.unstash.contains(item.key) ? "Taking ✓" : "Take") {
                            if model.unstash.remove(item.key) == nil { model.unstash.insert(item.key) }
                        }
                        .buttonStyle(NeonButton(color: Theme.orange.opacity(model.unstash.contains(item.key) ? 0.9 : 0.3)))
                    }
                    .padding(.horizontal, 10).padding(.vertical, 5).background(Color.white.opacity(0.04))
                }
            }
        }
    }
}
