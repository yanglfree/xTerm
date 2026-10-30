// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "xTerm",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "xTerm", targets: ["xTerm"])
    ],
    dependencies: [
        .package(url: "https://github.com/migueldeicaza/SwiftTerm.git", exact: "1.20.0")
    ],
    targets: [
        .target(
            name: "xTermCore",
            dependencies: [
                .product(name: "SwiftTerm", package: "SwiftTerm")
            ],
            path: "Sources/xTermCore"
        ),
        .executableTarget(
            name: "xTerm",
            dependencies: [
                "xTermCore",
                .product(name: "SwiftTerm", package: "SwiftTerm")
            ],
            path: "Sources/xTermApp"
        ),
        .testTarget(
            name: "xTermTests",
            dependencies: ["xTermCore"],
            path: "Tests/xTermTests"
        )
    ]
)
