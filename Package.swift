// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "CalendarPrayerWidgets",
  platforms: [.macOS(.v14)],
  dependencies: [
    .package(url: "https://github.com/batoulapps/adhan-swift.git", exact: "1.5.0")
  ],
  targets: [
    .executableTarget(
      name: "CalendarPrayerWidgets",
      dependencies: [.product(name: "Adhan", package: "adhan-swift")],
      resources: [.copy("Resources/cities.tsv"), .copy("Resources/chime.m4a")]),
    .testTarget(name: "CalendarPrayerWidgetsTests", dependencies: ["CalendarPrayerWidgets"]),
  ]
)
