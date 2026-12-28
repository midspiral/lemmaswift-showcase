import SwiftUI
import TalkTimerCore

@main
struct TalkTimerApp: App {
  @State private var store = TalkStore()

  var body: some Scene {
    WindowGroup {
      TalksLibraryView()
        .environment(store)
    }
  }
}
