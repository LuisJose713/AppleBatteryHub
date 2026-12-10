// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "BatteryCore", platforms: [.iOS(.v17), .macOS(.v14), .watchOS(.v10)], products: [.library(name: "BatteryCore", targets: ["BatteryCore"])], targets: [.target(name: "BatteryCore"), .testTarget(name: "BatteryCoreTests", dependencies: ["BatteryCore"])])
