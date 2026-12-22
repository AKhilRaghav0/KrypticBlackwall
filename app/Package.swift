// swift-tools-version:5.9
import PackageDescription
let package = Package(name: "Blackwall", platforms: [.macOS(.v14)],
    targets: [.executableTarget(name: "Blackwall", path: "Sources/Blackwall")])
