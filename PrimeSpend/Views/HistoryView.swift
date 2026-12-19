import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Purchase.date, order: .reverse) private var purchases: [Purchase]
    @AppStorage(Keys.currency) private var currency = AppCurrency.kzt.rawValue

    @State private var editor: EditorTarget?

    var body: some View {
        NavigationStack {
            List {
                ForEach(Weeks.groups(purchases)) { group in
                    Section {
                        ForEach(group.items) { purchase in
                            Button {
                                editor = .edit(purchase)
                            } label: {
                                row(purchase)
                            }
                            .listRowBackground(Color.white.opacity(0.05))
                        }
                        .onDelete { offsets in
                            for index in offsets { context.delete(group.items[index]) }
                        }
                    } header: {
                        HStack {
                            Text(Weeks.rangeLabel(group.start))
                            Spacer()
                            Text(Money.string(group.total, currency))
                                .monospacedDigit()
                        }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Palette.mist)
                        .textCase(nil)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(GraphiteBackground())
            .overlay {
                if purchases.isEmpty {
                    ContentUnavailableView(
                        "История пуста",
                        systemImage: "basket",
                        description: Text("Здесь появятся все покупки, сгруппированные по неделям")
                    )
                    .foregroundStyle(Palette.mist)
                }
            }
            .navigationTitle("История")
            .sheet(item: $editor) { target in
                PurchaseEditor(target: target)
            }
        }
    }

    private func row(_ purchase: Purchase) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(purchase.note.isEmpty ? "Продукты" : purchase.note)
                    .foregroundStyle(Palette.snow)
                Text(purchase.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(Money.locale)))
                    .font(.caption)
                    .foregroundStyle(Palette.mist)
            }
            Spacer()
            Text(Money.string(purchase.amount, currency, fraction: true))
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Palette.snow)
        }
        .contentShape(.rect)
    }
}
