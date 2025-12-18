// swift-tools-version:6.1

import PackageDescription

let package = Package(
    name: "ObjectID",

    products: [
        .library(name: "ObjectID", targets: ["ObjectID"])
    ],

    dependencies: [
        .package(url: "https://github.com/apple/swift-atomics", from: "1.3.0"),
    ],

    targets: [
        .target(
            name: "ObjectID",
            dependencies: [
                .product(name: "Atomics", package: "swift-atomics"),
            ],
            path: "Sources"
        )
    ],
    
    swiftLanguageModes: [.v5]
)
