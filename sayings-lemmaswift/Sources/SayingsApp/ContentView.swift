import SwiftUI
import SayingsCore

struct ContentView: View {
  @State var store: SayingsStore
  @State private var showingComposer = false
  @State private var editingSaying: Saying?

  var body: some View {
    ZStack(alignment: .bottom) {
      TabView {
        TodayView(store: store, onCompose: { showingComposer = true })
          .tabItem { Label("Now", systemImage: "sparkles") }

        LibraryView(
          store: store,
          onCompose: { showingComposer = true },
          onEdit: { saying in editingSaying = saying }
        )
        .tabItem { Label("Sayings", systemImage: "quote.bubble") }

        ScheduleView(store: store)
          .tabItem { Label("Schedule", systemImage: "calendar.badge.clock") }
      }
      .tint(SayingsTheme.accent)

      if let toast = store.lastToast {
        FloatingToast(message: toast)
          .padding(.bottom, 56)
          .transition(.move(edge: .bottom).combined(with: .opacity))
      }
    }
    .animation(.spring(duration: 0.28), value: store.lastToast)
    .frame(minWidth: 440, minHeight: 620)
    .sheet(isPresented: $showingComposer) {
      SayingEditorSheet(
        existing: nil,
        suggestedTags: store.allTags,
        onSave: { text, author, tags in
          store.addSaying(text: text, author: author, tags: tags)
          showingComposer = false
        },
        onCancel: { showingComposer = false }
      )
    }
    .sheet(item: $editingSaying) { saying in
      SayingEditorSheet(
        existing: saying,
        suggestedTags: store.allTags,
        onSave: { text, author, tags in
          store.editSaying(id: saying.id, text: text, author: author, tags: tags)
          editingSaying = nil
        },
        onCancel: { editingSaying = nil }
      )
    }
    .sheet(item: $store.deliveredSpotlight) { saying in
      DeliveredSpotlightSheet(saying: saying) {
        store.deliveredSpotlight = nil
      }
    }
  }
}
