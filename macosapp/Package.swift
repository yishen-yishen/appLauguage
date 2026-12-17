// swift-tools-version: 5.10
import PackageDescription
let package = Package(
    name: "AppLanguage",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "AppLanguage"),
        .testTarget(name: "AppLanguageTests", dependencies: ["AppLanguage"], path: "Tests")
    ]
)
