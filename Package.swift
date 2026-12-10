// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AgentCompanionStrict",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "AgtStrictCore", targets: ["AgtStrictCore"]),
        .executable(name: "AgentCompanionStrict", targets: ["AgtStrictApp"])
    ],
    targets: [
        // Only these targets are part of the Strict build. The imported upstream
        // targets remain as audit/reference material and are intentionally excluded.
        .target(name: "AgtStrictCore"),
        .executableTarget(name: "AgtStrictApp", dependencies: ["AgtStrictCore"]),
        .testTarget(name: "AgtStrictCoreTests", dependencies: ["AgtStrictCore"])
    ],
    swiftLanguageModes: [.v5]
)
