// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HX3Studio",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "HX3Studio", targets: ["HX3Studio"])
    ],
    targets: [
        .executableTarget(
            name: "HX3Studio",
            path: "Sources/HX3Studio",
            linkerSettings: [
                .linkedFramework("CoreMIDI"),
                .linkedFramework("CoreFoundation"),
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI")
            ]
        )
    ]
)
