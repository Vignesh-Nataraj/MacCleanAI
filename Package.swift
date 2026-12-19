// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "MacCleanAI",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "MacCleanAI", targets: ["MacCleanAI"])],
    targets: [.executableTarget(name: "MacCleanAI")]
)
