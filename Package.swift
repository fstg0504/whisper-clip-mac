// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "WhisperClip",
    platforms: [
        .macOS(.v13)
    ],
    targets: [
        .executableTarget(
            name: "WhisperClip",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("Carbon"),
                .linkedFramework("UserNotifications")
            ]
        )
    ]
)
