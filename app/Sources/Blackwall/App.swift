import SwiftUI

@main struct BlackwallApp: App {
    @StateObject private var model = Model()
    var body: some Scene {
        Window("Kryptic Blackwall CET", id: "main") {
            ContentView().environmentObject(model).frame(minWidth: 940, minHeight: 680)
                .preferredColorScheme(.dark).tint(Theme.cyan)
        }
        .windowStyle(.hiddenTitleBar)
    }
}

struct ContentView: View {
    @EnvironmentObject var model: Model

    var body: some View {
        Group {
            if model.folder == nil { Welcome() } else { browser }
        }
        .alert("Kryptic Blackwall CET", isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            Button("OK") {}
        } message: { Text(model.message ?? "") }
    }

    private var browser: some View {
        NavigationSplitView {
            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(model.saves) { save in
                        let selected = model.selection == save.path
                        Button { model.selection = save.path } label: {
                            SaveRow(save: save).padding(.horizontal, 8).padding(.vertical, 4)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(selected ? Theme.red.opacity(0.28) : Color.white.opacity(0.03), in: Cut())
                                .overlay(Cut().stroke(selected ? Theme.red : .clear, lineWidth: 1))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }.padding(8)
            }
            .background { ZStack { Theme.panel; Scanlines() } }
            .navigationSplitViewColumnWidth(min: 260, ideal: 300)
            .toolbar {
                Button { Task { await model.chooseFolder() } } label: { Label("Choose Save Folder", systemImage: "folder") }
                    .help(model.folder ?? "")
                Button { Task { await model.reload() } } label: { Label("Refresh", systemImage: "arrow.clockwise") }
            }
        } detail: {
            if model.info != nil { Editor() }
            else if model.busy { ProgressView("Reading save… this takes 10–15 seconds") }
            else { Text("Pick a save").foregroundStyle(.secondary) }
        }
        .task { await model.reload() }
        .onChange(of: model.selection) { Task { await model.load() } }
    }
}

struct Welcome: View {
    @EnvironmentObject var model: Model
    var body: some View {
        VStack(spacing: 0) {
            Banner(title: "KRYPTIC BLACKWALL", subtitle: "CET  //  Save editor for Cyberpunk 2077 on macOS", height: 260)
            VStack(spacing: 18) {
                Text("No saves were found in the usual place. Choose your saves folder, or the folder the game is installed in.")
                    .multilineTextAlignment(.center).frame(maxWidth: 440)
                Button("CHOOSE FOLDER") { Task { await model.chooseFolder() } }.buttonStyle(NeonButton())
                Text("Unofficial fan tool. Not affiliated with CD PROJEKT RED or the Cyber Engine Tweaks mod.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(40).frame(maxWidth: .infinity, maxHeight: .infinity)
        }.background(Theme.background)
    }
}

