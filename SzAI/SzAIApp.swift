import SwiftUI

@main
struct SzAIApp: App {
    @StateObject private var store = ChatStore()
    var body: some Scene {
        WindowGroup {
            ChatHomeView().environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}
