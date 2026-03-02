// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "QuandaPDF",
    platforms: [
        .iOS(.v17)
    ],
    targets: [
        .executableTarget(
            name: "QuandaPDF",
            path: "Sources/QuandaPDF"
        )
    ]
)
