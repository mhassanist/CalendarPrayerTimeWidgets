#!/usr/bin/env swift  // Draws the app icon, three cards like the widgets, and saves packaging/AppIcon.icns.
// Run from the project folder: swift scripts/make-icon.swift
import AppKit

let space = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ red: Double, _ green: Double, _ blue: Double, _ alpha: Double = 1) -> CGColor {
  CGColor(colorSpace: space, components: [red, green, blue, alpha])!
}

let white = color(1, 1, 1)
let orange = color(1, 0.62, 0.2)
let card = color(0.11, 0.11, 0.13, 0.92)

func circle(_ x: Double, _ y: Double, _ radius: Double) -> CGPath {
  CGPath(
    ellipseIn: CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius),
    transform: nil)
}

func rounded(_ x: Double, _ y: Double, _ width: Double, _ height: Double, _ radius: Double)
  -> CGPath
{
  CGPath(
    roundedRect: CGRect(x: x, y: y, width: width, height: height),
    cornerWidth: radius, cornerHeight: radius, transform: nil)
}

/// Draws on a 1024-point canvas, scaled to `pixels`.
func icon(pixels: Int) -> CGImage {
  let context = CGContext(
    data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  context.scaleBy(x: Double(pixels) / 1024, y: Double(pixels) / 1024)

  func fill(_ path: CGPath, _ color: CGColor) {
    context.addPath(path)
    context.setFillColor(color)
    context.fillPath()
  }

  let plate = rounded(100, 100, 824, 824, 186)
  context.saveGState()
  // Shadow sizes are in pixels, not scaled points.
  context.setShadow(
    offset: CGSize(width: 0, height: -12 * Double(pixels) / 1024),
    blur: 28 * Double(pixels) / 1024, color: color(0, 0, 0, 0.35))
  fill(plate, card)
  context.restoreGState()
  context.addPath(plate)
  context.clip()
  let sunset = [color(0.13, 0.2, 0.42), color(0.42, 0.33, 0.5), color(0.86, 0.5, 0.4)]
  context.drawLinearGradient(
    CGGradient(colorsSpace: space, colors: sunset as CFArray, locations: nil)!,
    start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])

  if pixels <= 32 {
    // Too small for details: just the three cards' colours.
    fill(rounded(200, 640, 624, 190, 60), card)
    fill(rounded(200, 417, 624, 190, 60), card)
    fill(rounded(200, 194, 624, 190, 60), card)
    fill(rounded(275, 690, 474, 90, 45), orange)
    fill(rounded(275, 467, 330, 90, 45), white)
    for (index, x) in [320.0, 512, 704].enumerated() {
      fill(circle(x, 289, 48), index == 1 ? orange : color(1, 1, 1, 0.7))
    }
    return context.makeImage()!
  }

  // Prayer times: a crescent and the countdown.
  fill(rounded(212, 612, 600, 192, 52), card)
  let bite = circle(320 + 25, 708 + 10, 49)
  fill(circle(320, 708, 60).subtracting(bite), white)
  fill(rounded(430, 683, 310, 50, 25), orange)

  // Clock.
  fill(rounded(212, 446, 600, 136, 52), card)
  context.setStrokeColor(white)
  context.setLineWidth(13)
  context.setLineCap(.round)
  context.addPath(circle(320, 514, 40))
  context.move(to: CGPoint(x: 320, y: 537))
  context.addLine(to: CGPoint(x: 320, y: 514))
  context.addLine(to: CGPoint(x: 337, y: 514))
  context.strokePath()
  fill(rounded(430, 489, 220, 50, 25), color(1, 1, 1, 0.9))

  // Calendar, with today highlighted.
  fill(rounded(212, 220, 600, 196, 52), card)
  for row in 0..<3 {
    for column in 0..<7 {
      let isToday = row == 1 && column == 4
      fill(
        circle(290 + Double(column) * 74, 370 - Double(row) * 52, isToday ? 24 : 14),
        isToday ? orange : color(1, 1, 1, 0.6))
    }
  }
  return context.makeImage()!
}

let folder = FileManager.default.temporaryDirectory
  .appendingPathComponent("\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: folder) }
for points in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
    let png = NSBitmapImageRep(cgImage: icon(pixels: points * scale))
      .representation(using: .png, properties: [:])!
    try png.write(to: folder.appendingPathComponent(name))
  }
}
let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", folder.path, "-o", "packaging/AppIcon.icns"]
try iconutil.run()
iconutil.waitUntilExit()
print(iconutil.terminationStatus == 0 ? "Saved packaging/AppIcon.icns" : "iconutil failed")
