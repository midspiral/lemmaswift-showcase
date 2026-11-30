import AppKit
import SwiftUI

@main
struct RopeEditorApp: App {
  init() {
    NSApplication.shared.setActivationPolicy(.regular)
    NSApplication.shared.activate(ignoringOtherApps: true)
  }

  var body: some Scene {
    WindowGroup("AVL Rope Studio") {
      ContentView()
    }
    .defaultSize(width: 1120, height: 740)
  }
}
