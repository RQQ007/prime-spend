import SwiftUI
import SwiftData

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Неделя", systemImage: "basket") {
                HomeView()
            }
            Tab("Статистика", systemImage: "chart.bar.xaxis") {
                StatsView()
            }
            Tab("История", systemImage: "list.bullet") {
                HistoryView()
            }
        }
        .tint(Palette.silver)
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}

#Preview {
    RootView()
        .preferredColorScheme(.dark)
        .modelContainer(PreviewData.container)
}

@MainActor
enum PreviewData {
    static let container: ModelContainer = {
        let container = try! ModelContainer(
            for: Purchase.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let shops = ["Пятёрочка", "ВкусВилл", "Рынок", "Перекрёсток", ""]
        let calendar = Calendar.app
        for week in 0..<20 {
            let base = calendar.date(byAdding: .weekOfYear, value: -week, to: .now) ?? .now
            for i in 0..<Int.random(in: 1...3) {
                let date = calendar.date(byAdding: .day, value: -i * 2, to: base) ?? base
                let amount = Double(Int.random(in: 900...4200))
                container.mainContext.insert(Purchase(amount: amount, date: date, note: shops.randomElement() ?? ""))
            }
        }
        return container
    }()
}
