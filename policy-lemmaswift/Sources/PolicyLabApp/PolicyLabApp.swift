import AppKit
import SwiftUI

@main
struct PolicyLabApp: App {
  init() {
    NSApplication.shared.setActivationPolicy(.regular)
    NSApplication.shared.activate(ignoringOtherApps: true)
  }

  var body: some Scene {
    WindowGroup("Policy & Zanzibar Access Lab") {
      ContentView()
    }
    .defaultSize(width: 1180, height: 740)
  }
}
