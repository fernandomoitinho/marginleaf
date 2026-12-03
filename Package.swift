// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Marginleaf",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Marginleaf", targets: ["Marginleaf"]),
    ],
    dependencies: [
        // GitHub's cmark fork (tables, task lists, strikethrough, autolinks).
        // Pinned to one commit of its `gfm` branch; update on purpose, and refresh THIRD-PARTY-NOTICES.md.
        .package(url: "https://github.com/swiftlang/swift-cmark.git",
                 revision: "437611671145d47e6d9679761b8a5987766f4ae5"),
    ],
    targets: [
        // Pure logic, no AppKit: unit-tested in CI.
        .target(
            name: "MarginleafCore",
            dependencies: [
                .product(name: "cmark-gfm", package: "swift-cmark"),
                .product(name: "cmark-gfm-extensions", package: "swift-cmark"),
            ]
        ),
        // The app itself (AppKit + WebKit).
        .executableTarget(
            name: "Marginleaf",
            dependencies: ["MarginleafCore"]
        ),
        .testTarget(
            name: "MarginleafCoreTests",
            dependencies: ["MarginleafCore"]
        ),
    ]
)
