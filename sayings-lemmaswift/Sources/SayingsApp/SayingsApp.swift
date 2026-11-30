import SwiftUI
#if os(macOS)
import AppKit
#endif

@main
struct SayingsApp: App {
  #if os(macOS)
  init() {
    NSApplication.shared.setActivationPolicy(.regular)
    NSApplication.shared.activate(ignoringOtherApps: true)
  }
  #endif

  var body: some Scene {
    WindowGroup {
      ContentView(store: SayingsStore())
    }
    #if os(macOS)
    .defaultSize(width: 480, height: 700)
    #endif
  }
}
