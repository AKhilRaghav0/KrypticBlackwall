import SwiftUI

/// What V already carries: change amounts, send things to the stash or delete them.
struct BackpackPage: View {
    @EnvironmentObject var model: Model
    @State private var search = ""

    private var shown: [Owned] {
        (model.info?.backpack ?? []).filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || $0.type.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        Card(title: "My inventory · \(model.info?.backpack.count ?? 0) items") {
            Text("Equipped gear, quest items and money are not listed, so they can't be lost here.").font(.caption).foregroundStyle(.secondary)
            TextField("Search by name or type…", text: $search).textFieldStyle(.plain).font(Theme.hud(14)).padding(10)
                .background(Color.white.opacity(0.06))
            LazyVStack(spacing: 4) {
                ForEach(shown) { item in row(item) }
            }
        }
    }

    private func row(_ item: Owned) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(item.name).font(Theme.hud(14)).strikethrough(model.removed.contains(item.key), color: Theme.red).lineLimit(1)
                Text(item.type).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            if item.quantity > 0 {
                TextField("", text: Binding(get: { model.amounts[item.key] ?? String(item.quantity) },
                                            set: { model.amounts[item.key] = $0.filter(\.isNumber) }))
                    .textFieldStyle(.plain).multilineTextAlignment(.trailing).font(Theme.hud(14)).frame(width: 64)
                    .padding(5).background(Color.white.opacity(0.06))
            }
            if item.canStash {
                Button(model.stashed.contains(item.key) ? "To stash ✓" : "Stash") {
                    model.removed.remove(item.key)
                    if model.stashed.remove(item.key) == nil { model.stashed.insert(item.key) }
                }
                .buttonStyle(NeonButton(color: Theme.orange.opacity(model.stashed.contains(item.key) ? 0.9 : 0.3)))
            }
            Button(model.removed.contains(item.key) ? "Undo" : "Delete") {
                model.stashed.remove(item.key)
                if model.removed.remove(item.key) == nil { model.removed.insert(item.key) }
            }
            .buttonStyle(NeonButton(color: Theme.red.opacity(model.removed.contains(item.key) ? 0.9 : 0.35)))
        }
        .padding(.horizontal, 10).padding(.vertical, 5).background(Color.white.opacity(0.04))
    }
}

struct Relationships: View {
    @EnvironmentObject var model: Model
    private let people = [("sq030_judy_lover", "Judy"), ("sq027_panam_lover", "Panam"), ("sq029_river_lover", "River"),
                          ("sq028_kerry_lover", "Kerry"), ("sq032_johnny_friend", "Johnny (friend)")]

    var body: some View {
        Card(title: "Relationships · experimental") {
            Text("Sets the story flag only. Quests you have not finished may overwrite it. Romance rules such as body type still apply to later scenes.")
                .font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 195), spacing: 10)], spacing: 10) {
                ForEach(people, id: \.0) { fact, name in
                    Tile(title: name, detail: fact, icon: "heart.fill",
                         isOn: Binding(get: { model.romance.contains(fact) },
                                       set: { if $0 { model.romance.insert(fact) } else { model.romance.remove(fact) } }))
                }
            }
        }
    }
}
