import AppKit
import SwiftUI

@main
struct CRDTSyncApp: App {
  init() {
    NSApplication.shared.setActivationPolicy(.regular)
    NSApplication.shared.activate(ignoringOtherApps: true)
  }

  var body: some Scene {
    WindowGroup("CRDT Sync Lab") {
      ContentView()
    }
    .defaultSize(width: 1220, height: 780)
  }
}
