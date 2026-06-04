// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Swizzle",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "Swizzle", targets: ["Swizzle"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "Swizzle",
            dependencies: [],
            resources: [
                .process("Resources")
            ],
            swiftSettings: [
                .define("APP_STORE", .when(configuration: .release))
            ]
        ),
        .testTarget(
            name: "SwizzleTests",
            dependencies: ["Swizzle"]
        )
    ]
)
