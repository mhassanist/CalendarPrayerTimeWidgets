import AppKit
import Combine
import SwiftUI

/// One borderless desktop window per widget, shown or hidden to follow the settings.
@MainActor
final class WidgetWindows {
  private var windows: [WidgetKind: NSWindow] = [:]
  private var subscription: AnyCancellable?

  init(time: TimeModel, settings: WidgetSettings, openSettings: @escaping () -> Void) {
    var top = (NSScreen.main?.visibleFrame.maxY ?? 0) - 24
    for kind in WidgetKind.allCases {
      let window = Self.makeWindow(
        WidgetView(kind: kind, time: time, settings: settings, openSettings: openSettings))
      if !window.setFrameUsingName(kind.frameName), let visible = NSScreen.main?.visibleFrame {
        // First run: stack the widgets down the right edge.
        window.setFrameOrigin(
          NSPoint(x: visible.maxX - window.frame.width - 24, y: top - window.frame.height))
      }
      top -= window.frame.height + 16
      window.setFrameAutosaveName(kind.frameName)
      windows[kind] = window
    }
    subscription = settings.$visible.sink { [weak self] visible in
      self?.show(visible)
    }
  }

  private func show(_ visible: Set<WidgetKind>) {
    for (kind, window) in windows {
      if visible.contains(kind) {
        window.orderFront(nil)
      } else {
        window.orderOut(nil)
      }
    }
  }

  private static func makeWindow(_ view: WidgetView) -> NSWindow {
    let hosting = NSHostingView(rootView: view)
    hosting.setFrameSize(hosting.fittingSize)
    let window = NSWindow(
      contentRect: NSRect(origin: .zero, size: hosting.fittingSize),
      styleMask: [.borderless],
      backing: .buffered,
      defer: false
    )
    window.contentView = hosting
    window.isReleasedWhenClosed = false
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = true
    window.isMovableByWindowBackground = true
    // Sits on the desktop: above icons, below normal windows.
    window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
    window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
    return window
  }
}
