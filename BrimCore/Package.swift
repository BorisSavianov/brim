// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "BrimCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "BrimCore", targets: ["BrimCore"])],
    targets: [
        .target(name: "BrimCore"),
        .testTarget(name: "BrimCoreTests", dependencies: ["BrimCore"]),
    ],
    swiftLanguageModes: [.v5]
)
