import SwiftUI
import SwiftData

@main
struct PrimeSpendApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
        .modelContainer(for: Purchase.self)
    }
}
