// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PM2GUI",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "PM2GUI",
            targets: ["PM2GUI"]
        )
    ],
    targets: [
        .executableTarget(
            name: "PM2GUI"
        ),
        .testTarget(
            name: "PM2GUITests",
            dependencies: ["PM2GUI"]
        )
    ]
)
