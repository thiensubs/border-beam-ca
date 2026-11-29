// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BeamBorder",
    platforms: [.macOS(.v12)],
    products: [
        .library(name: "BeamBorder", targets: ["BeamBorder"]),
        .executable(name: "BeamBorderDemo", targets: ["BeamBorderDemo"]),
        .executable(name: "BeamBorderSelfTest", targets: ["BeamBorderSelfTest"]),
        .executable(name: "BeamBorderMemoryBench", targets: ["BeamBorderMemoryBench"]),
        .executable(name: "BeamBorderAudit", targets: ["BeamBorderAudit"]),
        .executable(name: "BeamBorderGif", targets: ["BeamBorderGif"]),
        .executable(name: "BeamBorderShowcase", targets: ["BeamBorderShowcase"]),
    ],
    targets: [
        .target(name: "BeamBorder"),
        .executableTarget(name: "BeamBorderDemo", dependencies: ["BeamBorder"]),
        .executableTarget(name: "BeamBorderSelfTest", dependencies: ["BeamBorder"]),
        .executableTarget(name: "BeamBorderMemoryBench", dependencies: ["BeamBorder"]),
        .executableTarget(name: "BeamBorderAudit", dependencies: ["BeamBorder"]),
        .executableTarget(name: "BeamBorderGif", dependencies: ["BeamBorder"]),
        .executableTarget(name: "BeamBorderShowcase", dependencies: ["BeamBorder"]),
    ]
)
