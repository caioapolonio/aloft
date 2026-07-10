// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Aloft",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Aloft",
            path: "Sources/Aloft"
        )
    ]
)
