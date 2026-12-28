import KitchenScaleCore
import SwiftUI

@main
struct KitchenScaleApp: App {
    @State private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            ContentTabView(store: store)
        }
    }
}

struct ContentTabView: View {
    @Bindable var store: AppStore
    @State private var selectedTab: AppTab = .recipes

    enum AppTab: Hashable {
        case recipes
        case bakersMath
        case timeline
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            RecipesTabView(store: store)
                .tabItem {
                    Label("Recipes", systemImage: "book.pages")
                }
                .tag(AppTab.recipes)

            BakersMathTabView(store: store, onExportedToRecipes: {
                selectedTab = .recipes
            })
            .tabItem {
                Label("Baker's Math", systemImage: "scalemass")
            }
            .tag(AppTab.bakersMath)

            TimelineTabView(store: store)
                .tabItem {
                    Label("Timeline", systemImage: "timer")
                }
                .tag(AppTab.timeline)
        }
        .tint(.orange)
    }
}
