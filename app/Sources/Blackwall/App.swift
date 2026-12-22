import SwiftUI

@main struct BlackwallApp: App {
    @StateObject private var model = Model()
    var body: some Scene {
        Window("Kryptic Blackwall", id: "main") {
            ContentView().environmentObject(model).frame(minWidth: 1060, minHeight: 720)
                .preferredColorScheme(.dark).tint(Theme.red)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1240, height: 800)
    }
}

struct ContentView: View {
    @EnvironmentObject var model: Model

    var body: some View {
        Group {
            if model.folder == nil { Welcome() } else { browser }
        }
        .alert("Kryptic Blackwall", isPresented: Binding(get: { model.message != nil }, set: { if !$0 { model.message = nil } })) {
            Button("OK") {}
        } message: { Text(model.message ?? "") }
    }

    private var browser: some View {
        Shell()
            .task { await model.reload() }
            .onChange(of: model.selection) { Task { await model.load() } }
    }
}

struct Welcome: View {
    @EnvironmentObject var model: Model
    var body: some View {
        VStack(spacing: 0) {
            Banner(title: "Kryptic Blackwall", subtitle: "Save editor for Cyberpunk 2077 on macOS", height: 260)
            VStack(spacing: 18) {
                Text("No saves were found in the usual place. Choose your saves folder, or the folder the game is installed in.")
                    .multilineTextAlignment(.center).frame(maxWidth: 440)
                Button("Choose Folder") { Task { await model.chooseFolder() } }.buttonStyle(NeonButton())
                Text("Unofficial fan tool. Not affiliated with CD PROJEKT RED.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(40).frame(maxWidth: .infinity, maxHeight: .infinity)
        }.background(Theme.background)
    }
}

