// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "PanchapakshiCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "PanchapakshiCore", targets: ["PanchapakshiCore"])],
    targets: [
        .target(name: "PanchapakshiCore"),
        .testTarget(name: "PanchapakshiCoreTests", dependencies: ["PanchapakshiCore"])
    ]
)
