// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Maga-power",
    platforms: [
        .iOS(.v16),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "Maga-power",
            targets: ["Calculator"]
        ),
    ],
    targets: [
        .target(
            name: "Calculator"
        ),
    ]
)