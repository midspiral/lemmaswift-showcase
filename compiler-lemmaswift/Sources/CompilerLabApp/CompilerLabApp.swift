import AppKit
import SwiftUI

@main
struct CompilerLabApp: App {
  init() {
    NSApplication.shared.setActivationPolicy(.regular)
    NSApplication.shared.activate(ignoringOtherApps: true)
  }

  var body: some Scene {
    WindowGroup("CompCert-Style AST → VM Debugger") {
      ContentView()
    }
    .defaultSize(width: 1180, height: 740)
  }
}
