import DecisionCore
import SwiftUI

// SwiftUI Identifiable conformances live in the app shell so the verified
// DecisionCore package stays strictly within LemmaSwift's whitelisted
// standard-library protocols for structural Equatable verification.
extension DecisionFactor: @retroactive Identifiable {}
extension Decision: @retroactive Identifiable {}

@main
struct DecidoApp: App {
  @State private var store = DecisionStore()

  var body: some Scene {
    WindowGroup {
      DecisionsLibraryView()
        .environment(store)
    }
  }
}
