// swift-tools-version: 5.9
import PackageDescription
import AppleProductTypes
let package = Package(
    name: "BlockBlind",
    platforms: [.iOS(.v17)],
    products: [
        .iOSApplication(
            name: "防瞎",
            targets: ["AppModule"],
            bundleIdentifier: "local.jeffery.blockblind.ipad",
            displayVersion: "0.2.0",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .star),
            accentColor: .presetColor(.blue),
            supportedDeviceFamilies: [.pad],
            supportedInterfaceOrientations: [.portrait, .landscapeRight, .landscapeLeft, .portraitUpsideDown]
        )
    ],
    targets: [.executableTarget(name: "AppModule",path: ".",resources:[.process("Resources")])]
)
