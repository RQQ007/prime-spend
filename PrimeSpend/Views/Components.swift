import SwiftUI
import Charts

/// Строка покупки в стеклянной капсуле.
struct PurchaseRow: View {
    let purchase: Purchase
    let currency: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "basket")
                .font(.body.weight(.medium))
                .foregroundStyle(Palette.silver)
                .frame(width: 40, height: 40)
                .background(Circle().fill(Color.white.opacity(0.06)))

            VStack(alignment: .leading, spacing: 2) {
                Text(purchase.note.isEmpty ? "Продукты" : purchase.note)
                    .font(.body.weight(.medium))
                    .foregroundStyle(Palette.snow)
                    .lineLimit(1)
                Text(purchase.date.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Money.locale)))
                    .font(.caption)
                    .foregroundStyle(Palette.mist)
            }

            Spacer(minLength: 8)

            Text(Money.string(purchase.amount, currency, fraction: true))
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Palette.snow)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(.rect)
        .glassEffect(.regular, in: .rect(cornerRadius: 22))
    }
}

/// Шкала недельного бюджета.
struct BudgetBar: View {
    let spent: Double
    let budget: Double
    let currency: String

    var body: some View {
        let ratio = min(max(spent / budget, 0), 1)
        let left = budget - spent
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(spent > budget ? Palette.warn : Palette.silver)
                        .frame(width: max(8, geo.size.width * ratio))
                }
            }
            .frame(height: 8)

            HStack {
                Text(left >= 0
                     ? "Осталось \(Money.string(left, currency))"
                     : "Сверх бюджета \(Money.string(-left, currency))")
                Spacer()
                Text("из \(Money.string(budget, currency))")
            }
            .font(.caption)
            .foregroundStyle(left >= 0 ? Palette.mist : Palette.warn)
        }
        .animation(.snappy, value: spent)
    }
}

/// Небольшой график последних недель для главного экрана.
struct WeekBars: View {
    let weeks: [WeekBucket]
    let highlight: Date

    var body: some View {
        Chart(weeks) { week in
            BarMark(
                x: .value("Неделя", week.start, unit: .weekOfYear),
                y: .value("Сумма", week.total),
                width: .ratio(0.62)
            )
            .cornerRadius(6)
            .foregroundStyle(week.start == highlight ? Palette.silver : Palette.steel.opacity(0.85))
        }
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: weeks.map(\.start)) { value in
                AxisValueLabel(centered: true) {
                    Text((value.as(Date.self) ?? .now).formatted(.dateTime.day().month(.twoDigits).locale(Money.locale)))
                        .font(.caption2)
                        .foregroundStyle(Palette.mist)
                }
            }
        }
        .environment(\.calendar, Calendar.app)
    }
}

/// Плитка с показателем на экране статистики.
struct KPITile: View {
    let title: String
    let value: String
    let caption: String
    var tone: Color = Palette.snow

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(Palette.mist)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(tone)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            Text(caption)
                .font(.caption2)
                .foregroundStyle(Palette.mist)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .glassCard(radius: 24, padding: 16)
    }
}

/// Стеклянная клавиша цифровой клавиатуры.
struct KeyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// Своя клавиатура для суммы: быстрее системной и в стиле приложения.
struct Keypad: View {
    @Binding var input: String
    var onKey: () -> Void = {}

    private let keys = ["1", "2", "3", "4", "5", "6", "7", "8", "9", ",", "0", "⌫"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        GlassEffectContainer(spacing: 10) {
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(keys, id: \.self) { key in
                    Button {
                        tap(key)
                    } label: {
                        Group {
                            if key == "⌫" {
                                Image(systemName: "delete.left")
                            } else {
                                Text(key)
                            }
                        }
                        .font(.system(size: 28, weight: .medium))
                        .foregroundStyle(Palette.snow)
                        .frame(maxWidth: .infinity)
                        .frame(height: 60)
                        .contentShape(.rect)
                    }
                    .buttonStyle(KeyStyle())
                    .accessibilityLabel(key == "⌫" ? "Стереть" : key)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: input)
    }

    private func tap(_ key: String) {
        onKey()
        switch key {
        case "⌫":
            if !input.isEmpty { input.removeLast() }
        case ",":
            guard !input.contains(",") else { return }
            input = input.isEmpty ? "0," : input + ","
        default:
            if let comma = input.firstIndex(of: ",") {
                // не больше двух знаков после запятой
                guard input.distance(from: comma, to: input.endIndex) <= 2 else { return }
            } else {
                if input == "0" { input = key; return }
                guard input.count < 7 else { return }
            }
            input += key
        }
    }
}
