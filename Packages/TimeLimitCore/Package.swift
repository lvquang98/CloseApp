// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "TimeLimitCore",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [
        .library(name: "TimeLimitCore", targets: ["TimeLimitCore"])
    ],
    targets: [
        .target(name: "TimeLimitCore"),
        .testTarget(name: "TimeLimitCoreTests", dependencies: ["TimeLimitCore"])
    ]
)
