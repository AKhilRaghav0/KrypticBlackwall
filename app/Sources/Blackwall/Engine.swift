import Foundation

struct Save: Decodable, Identifiable, Hashable {
    let name, path, modified: String
    let level, streetCred: Int
    let hours: Double
    let screenshot: String?
    var id: String { path }
}
struct Program: Decodable, Identifiable, Hashable { let id, name: String }
struct Info: Decodable {
    let money: UInt32
    let deck: String?
    let slots: [String]
    let programs: [Program]
    let stats: [String: Double]
}
struct Created: Decodable { let created: String; let log: [String] }
struct EngineError: LocalizedError, Decodable { let error: String; var errorDescription: String? { error } }

/// Runs the bundled C# engine, which does all reading and writing of save files.
enum Engine {
    static var savesRoot: String {
        ProcessInfo.processInfo.environment["BLACKWALL_SAVES"]
            ?? NSHomeDirectory() + "/Library/Application Support/CD Projekt Red/Cyberpunk 2077/saves"
    }

    static func run<T: Decodable>(_ type: T.Type, _ args: [String]) async throws -> T {
        try await Task.detached {
            let process = Process()
            process.executableURL = Bundle.main.resourceURL!.appendingPathComponent("engine/CP2077MacEditor")
            process.arguments = args
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = FileHandle.nullDevice
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard let line = String(decoding: data, as: UTF8.self).split(separator: "\n").last(where: { $0.hasPrefix("##JSON##") })
            else { throw EngineError(error: "The save engine stopped without a result (code \(process.terminationStatus)).") }
            let json = Data(line.dropFirst(8).utf8)
            if let failure = try? JSONDecoder().decode(EngineError.self, from: json) { throw failure }
            return try JSONDecoder().decode(T.self, from: json)
        }.value
    }
}
