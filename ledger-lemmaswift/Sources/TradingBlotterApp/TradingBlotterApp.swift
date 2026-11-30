import AppKit
import SwiftUI

@main
struct TradingBlotterApp: App {
  init() {
    NSApplication.shared.setActivationPolicy(.regular)
    NSApplication.shared.activate(ignoringOtherApps: true)
  }

  var body: some Scene {
    WindowGroup("Clearinghouse & Limit Order Book") {
      ContentView()
    }
    .defaultSize(width: 1180, height: 740)
  }
}
