import AppKit
import SwiftUI

@main
struct RaftLabApp: App {
  init() {
    NSApplication.shared.setActivationPolicy(.regular)
    NSApplication.shared.activate(ignoringOtherApps: true)
  }

  var body: some Scene {
    WindowGroup("Raft Consensus Lab") {
      ContentView()
    }
    .defaultSize(width: 1180, height: 740)
  }
}
