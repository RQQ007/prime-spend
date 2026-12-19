import SwiftUI
import SwiftData
import CoreTransferable
import UniformTypeIdentifiers

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Purchase.date) private var purchases: [Purchase]
    @AppStorage(Keys.currency) private var currency = AppCurrency.rub.rawValue
    @AppStorage(Keys.budget) private var budget: Double = 0

    @State private var confirmWipe = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Валюта") {
                    Picker("Валюта", selection: $currency) {
                        ForEach(AppCurrency.allCases) { item in
                            Text("\(item.symbol)  \(item.title)").tag(item.rawValue)
                        }
                    }
                    .pickerStyle(.navigationLink)
                }
                .listRowBackground(Color.white.opacity(0.05))

                Section {
                    HStack {
                        TextField("0", value: $budget, format: .number.locale(Money.locale))
                            .keyboardType(.numberPad)
                            .monospacedDigit()
                        Text(AppCurrency(rawValue: currency)?.symbol ?? "₽")
                            .foregroundStyle(Palette.mist)
                    }
                } header: {
                    Text("Бюджет на неделю")
                } footer: {
                    Text("Оставьте 0, если бюджет не нужен. Иначе на главной появится шкала остатка, а на графике — линия бюджета.")
                }
                .listRowBackground(Color.white.opacity(0.05))

                Section("Данные") {
                    ShareLink(
                        item: CSVExport(text: csv),
                        preview: SharePreview("Траты на продукты.csv")
                    ) {
                        Label("Экспорт в CSV", systemImage: "square.and.arrow.up")
                    }
                    .disabled(purchases.isEmpty)

                    Button("Удалить все траты", systemImage: "trash", role: .destructive) {
                        confirmWipe = true
                    }
                    .disabled(purchases.isEmpty)
                }
                .listRowBackground(Color.white.opacity(0.05))
            }
            .scrollContentBackground(.hidden)
            .background(GraphiteBackground())
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово", systemImage: "checkmark") { dismiss() }
                }
            }
            .confirmationDialog("Удалить все траты?", isPresented: $confirmWipe, titleVisibility: .visible) {
                Button("Удалить \(purchases.count) \(RU.plural(purchases.count, ("запись", "записи", "записей")))", role: .destructive) {
                    try? context.delete(model: Purchase.self)
                    try? context.save()
                }
            } message: {
                Text("Это действие нельзя отменить.")
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var csv: String {
        let dateStyle = Date.ISO8601FormatStyle().year().month().day()
        var lines = ["date;amount;note"]
        for purchase in purchases {
            let note = purchase.note.replacingOccurrences(of: ";", with: ",")
            let amount = String(format: "%.2f", purchase.amount)
            lines.append("\(purchase.date.formatted(dateStyle));\(amount);\(note)")
        }
        return lines.joined(separator: "\n")
    }
}

struct CSVExport: Transferable {
    let text: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .commaSeparatedText) { export in
            Data(export.text.utf8)
        }
        .suggestedFileName("traty.csv")
    }
}
