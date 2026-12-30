// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "crypto-price",
    platforms: [.macOS(.v26)],
    targets: [
        // Copied from Tinycast by scripts/sync-protocol.sh. Never edit.
        .target(name: "TinycastProtocol"),
        .target(name: "ExtensionKit", dependencies: ["TinycastProtocol"]),
        .executableTarget(name: "crypto-price", dependencies: ["ExtensionKit"], path: "Sources/CryptoPrice"),
        .testTarget(
            name: "CryptoPriceTests", dependencies: ["crypto-price", "ExtensionKit", "TinycastProtocol"]),
    ]
)
