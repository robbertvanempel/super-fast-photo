// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "SuperFastPhoto",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "SuperFastPhoto", targets: ["SuperFastPhoto"])],
    targets: [
        .target(name: "PhotoCore"),
        .executableTarget(name: "SuperFastPhoto", dependencies: ["PhotoCore"]),
        .executableTarget(name: "PhotoChecks", dependencies: ["PhotoCore"], path: "Tests/PhotoChecks"),
    ]
)
