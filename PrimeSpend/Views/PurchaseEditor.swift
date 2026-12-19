import SwiftUI
import SwiftData

/// Экран ввода: крупная сумма, своя клавиатура, дата и магазин.
struct PurchaseEditor: View {
    let target: EditorTarget

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Keys.currency) private var currency = AppCurrency.kzt.rawValue
    @Query(sort: \Purchase.date, order: .reverse) private var all: [Purchase]

    @State private var input = ""
    @State private var date = Date.now
    @State private var note = ""
    @State private var didLoad = false
    @State private var saved = false
    @FocusState private var noteFocused: Bool

    private var editingPurchase: Purchase? {
        if case .edit(let purchase) = target { return purchase }
        return nil
    }

    private var value: Double {
        Double(input.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                amountDisplay
                meta
                if !suggestions.isEmpty { chips }
                Spacer(minLength: 0)
                Keypad(input: $input) { noteFocused = false }
                saveButton
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
            .background(GraphiteBackground())
            .navigationTitle(target.isEditing ? "Изменить" : "Новая трата")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                if let purchase = editingPurchase {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Удалить", systemImage: "trash", role: .destructive) {
                            context.delete(purchase)
                            try? context.save()
                            dismiss()
                        }
                        .tint(Palette.warn)
                    }
                }
            }
            .onAppear(perform: load)
        }
        .presentationDetents([.large])
        .presentationCornerRadius(36)
        .sensoryFeedback(.success, trigger: saved)
    }

    // MARK: - Блоки

    private var amountDisplay: some View {
        VStack(spacing: 6) {
            Text(display)
                .font(.system(size: 64, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(input.isEmpty ? Palette.steel : Palette.snow)
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.2), value: input)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
            Text("Неделя \(Weeks.rangeLabel(Weeks.start(of: date)))")
                .font(.footnote)
                .foregroundStyle(Palette.mist)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
    }

    private var meta: some View {
        HStack(spacing: 10) {
            DatePicker("Дата", selection: $date, displayedComponents: .date)
                .labelsHidden()
                .environment(\.locale, Money.locale)
                .environment(\.calendar, Calendar.app)

            TextField("Магазин или заметка", text: $note)
                .focused($noteFocused)
                .submitLabel(.done)
                .foregroundStyle(Palette.snow)
                .padding(.horizontal, 16)
                .frame(height: 44)
                .glassEffect(.regular.interactive(), in: .capsule)
        }
    }

    private var chips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(suggestions, id: \.self) { item in
                    Button(item) {
                        note = (note == item) ? "" : item
                    }
                    .buttonStyle(.glass)
                    .tint(note == item ? Palette.silver : nil)
                    .font(.subheadline.weight(.medium))
                }
            }
            .padding(.vertical, 2)
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(.selection, trigger: note)
    }

    private var saveButton: some View {
        Button(action: save) {
            Text(target.isEditing ? "Сохранить" : "Добавить")
                .font(.headline)
                .foregroundStyle(value > 0 ? Palette.ink : Palette.mist)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
        }
        .buttonStyle(.glassProminent)
        .tint(Palette.silver)
        .controlSize(.large)
        .disabled(value <= 0)
    }

    // MARK: - Логика

    private var display: String {
        let symbol = AppCurrency(rawValue: currency)?.symbol ?? "₸"
        guard !input.isEmpty else { return "0 \(symbol)" }
        let parts = input.split(separator: ",", omittingEmptySubsequences: false)
        let integer = Int(parts.first ?? "") ?? 0
        var text = integer.formatted(.number.grouping(.automatic).locale(Money.locale))
        if parts.count > 1 { text += "," + parts[1] }
        return text + " " + symbol
    }

    /// Последние уникальные заметки — в один тап.
    private var suggestions: [String] {
        var seen = Set<String>()
        var result: [String] = []
        for purchase in all where !purchase.note.isEmpty {
            if seen.insert(purchase.note).inserted { result.append(purchase.note) }
            if result.count == 6 { break }
        }
        return result
    }

    private func load() {
        guard !didLoad else { return }
        didLoad = true
        if case .edit(let purchase) = target {
            date = purchase.date
            note = purchase.note
            input = Self.inputString(purchase.amount)
        }
    }

    private func save() {
        guard value > 0 else { return }
        let cleanNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        switch target {
        case .new:
            context.insert(Purchase(amount: value, date: date, note: cleanNote))
        case .edit(let purchase):
            purchase.amount = value
            purchase.date = date
            purchase.note = cleanNote
        }
        try? context.save()
        saved.toggle()
        dismiss()
    }

    static func inputString(_ amount: Double) -> String {
        let rounded = (amount * 100).rounded() / 100
        if rounded == rounded.rounded() { return String(Int(rounded)) }
        var text = String(format: "%.2f", rounded).replacingOccurrences(of: ".", with: ",")
        if text.hasSuffix("0") { text.removeLast() }
        return text
    }
}
