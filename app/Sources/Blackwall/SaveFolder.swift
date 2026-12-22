import AppKit

/// Finds the folder that holds the save folders, from a default location or whatever the person picks.
enum SaveFolder {
    private static let key = "savesFolder"
    static let standard = NSHomeDirectory() + "/Library/Application Support/CD Projekt Red/Cyberpunk 2077/saves"

    static var initial: String? {
        if let forced = ProcessInfo.processInfo.environment["BLACKWALL_SAVES"] { return forced }
        let remembered = UserDefaults.standard.string(forKey: key)
        return [remembered, standard].compactMap { $0 }.first(where: holdsSaves)
    }

    /// True when at least one direct subfolder contains a sav.dat.
    static func holdsSaves(_ folder: String) -> Bool {
        let files = FileManager.default
        return ((try? files.contentsOfDirectory(atPath: folder)) ?? []).contains { files.fileExists(atPath: "\(folder)/\($0)/sav.dat") }
    }

    /// Accepts the saves folder itself, one save inside it, a folder above it, or the game's install folder.
    static func resolve(_ picked: String) -> String? {
        let files = FileManager.default
        var candidates = [picked, picked + "/saves", picked + "/Cyberpunk 2077/saves",
                          picked + "/CD Projekt Red/Cyberpunk 2077/saves",
                          picked + "/Data/Library/Application Support/CD Projekt Red/Cyberpunk 2077/saves"]
        if files.fileExists(atPath: picked + "/sav.dat") { candidates.insert((picked as NSString).deletingLastPathComponent, at: 0) }
        if files.fileExists(atPath: picked + "/Cyberpunk2077.app") || files.fileExists(atPath: picked + "/archive") { candidates.append(standard) }
        return candidates.first(where: holdsSaves)
    }

    static func remember(_ folder: String) { UserDefaults.standard.set(folder, forKey: key) }

    @MainActor static func ask() -> String? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.showsHiddenFiles = true
        panel.directoryURL = URL(fileURLWithPath: NSHomeDirectory() + "/Library/Application Support")
        panel.message = "Choose your Cyberpunk 2077 “saves” folder (or the game folder)."
        panel.prompt = "Use This Folder"
        return panel.runModal() == .OK ? panel.url?.path : nil
    }
}
