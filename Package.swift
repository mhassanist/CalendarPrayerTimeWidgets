// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "CalendarPrayerWidgets",
  platforms: [.macOS(.v14)],
  targets: [
    .executableTarget(name: "CalendarPrayerWidgets"),
    .testTarget(name: "CalendarPrayerWidgetsTests", dependencies: ["CalendarPrayerWidgets"]),
  ]
)
