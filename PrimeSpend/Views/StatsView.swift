import SwiftUI
import SwiftData
import Charts

enum StatsRange: Int, CaseIterable, Identifiable {
    case weeks8 = 8
    case months3 = 13
    case months6 = 26
    case year = 52

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .weeks8: "8 нед"
        case .months3: "3 мес"
        case .months6: "6 мес"
        case .year: "Год"
        }
    }

    var monthCount: Int { self == .year ? 12 : 6 }
}

struct StatsView: View {
    @Query(sort: \Purchase.date) private var purchases: [Purchase]
    @AppStorage(Keys.currency) private var currency = AppCurrency.kzt.rawValue
    @AppStorage(Keys.budget) private var budget: Double = 0

    @State private var range: StatsRange = .months3
    @State private var selected: Date?

    var body: some View {
        let all = Weeks.buckets(purchases, count: range.rawValue * 2)
        let current = PeriodSummary(weeks: Array(all.suffix(range.rawValue)))
        let previous = PeriodSummary(weeks: Array(all.prefix(range.rawValue)))

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Период", selection: $range) {
                        ForEach(StatsRange.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.bottom, 4)

                    if purchases.isEmpty {
                        empty
                    } else {
                        weeklyChart(current)
                        kpis(current, previous)
                        monthlyChart
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                .animation(.snappy, value: range)
            }
            .scrollIndicators(.hidden)
            .background(GraphiteBackground())
            .navigationTitle("Статистика")
            .onChange(of: range) { selected = nil }
        }
    }

    // MARK: - Недельный график

    private func weeklyChart(_ summary: PeriodSummary) -> some View {
        let selectedWeek = selected.flatMap { date in
            summary.weeks.first { $0.start == Weeks.start(of: date) }
        }

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(selectedWeek.map { Weeks.rangeLabel($0.start) } ?? "В среднем за неделю")
                    .font(.subheadline)
                    .foregroundStyle(Palette.mist)
                Text(Money.string(selectedWeek?.total ?? summary.average, currency))
                    .font(.system(size: 34, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Palette.snow)
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.2), value: selectedWeek?.total)
            }

            Chart {
                ForEach(summary.weeks) { week in
                    BarMark(
                        x: .value("Неделя", week.start, unit: .weekOfYear),
                        y: .value("Сумма", week.total),
                        width: .ratio(0.62)
                    )
                    .cornerRadius(range == .year ? 2 : 5)
                    .foregroundStyle(color(for: week, selected: selectedWeek))
                }

                if summary.average > 0 {
                    RuleMark(y: .value("Среднее", summary.average))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .foregroundStyle(Palette.silver.opacity(0.55))
                }

                if budget > 0 {
                    RuleMark(y: .value("Бюджет", budget))
                        .lineStyle(StrokeStyle(lineWidth: 1))
                        .foregroundStyle(Palette.warn.opacity(0.5))
                }
            }
            .chartXSelection(value: $selected)
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine()
                        .foregroundStyle(Color.white.opacity(0.07))
                    AxisValueLabel {
                        Text(Money.compact(value.as(Double.self) ?? 0))
                            .font(.caption2)
                            .foregroundStyle(Palette.mist)
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .automatic(desiredCount: 5)) { value in
                    AxisValueLabel {
                        Text((value.as(Date.self) ?? .now).formatted(.dateTime.day().month(.abbreviated).locale(Money.locale)))
                            .font(.caption2)
                            .foregroundStyle(Palette.mist)
                    }
                }
            }
            .environment(\.calendar, Calendar.app)
            .frame(height: 220)

            HStack(spacing: 14) {
                legend(color: Palette.silver.opacity(0.55), dashed: true, title: "среднее")
                if budget > 0 { legend(color: Palette.warn.opacity(0.6), dashed: false, title: "бюджет") }
                Spacer()
                Text("Проведите по графику")
                    .font(.caption2)
                    .foregroundStyle(Palette.steel)
            }
        }
        .glassCard()
        .sensoryFeedback(.selection, trigger: selectedWeek?.start)
    }

    private func color(for week: WeekBucket, selected: WeekBucket?) -> Color {
        if let selected {
            return week.start == selected.start ? Palette.snow : Palette.steel.opacity(0.55)
        }
        if budget > 0 && week.total > budget { return Palette.warn.opacity(0.85) }
        return Palette.silver.opacity(0.8)
    }

    private func legend(color: Color, dashed: Bool, title: String) -> some View {
        HStack(spacing: 6) {
            Path { path in
                path.move(to: CGPoint(x: 0, y: 1))
                path.addLine(to: CGPoint(x: 16, y: 1))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 1.5, dash: dashed ? [3, 3] : []))
            .frame(width: 16, height: 2)
            Text(title)
                .font(.caption2)
                .foregroundStyle(Palette.mist)
        }
    }

    // MARK: - Показатели

    private func kpis(_ current: PeriodSummary, _ previous: PeriodSummary) -> some View {
        let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        let weeksActive = current.activeWeeks.count
        let count = current.purchaseCount

        return LazyVGrid(columns: columns, spacing: 12) {
            KPITile(
                title: "Всего",
                value: Money.string(current.total, currency),
                caption: "\(weeksActive) \(RU.plural(weeksActive, ("неделя", "недели", "недель"))) с покупками"
            )
            trendTile(current, previous)
            KPITile(
                title: "Средний чек",
                value: Money.string(current.averageCheck, currency),
                caption: "\(count) \(RU.plural(count, ("покупка", "покупки", "покупок")))"
            )
            KPITile(
                title: "Самая дорогая",
                value: current.maxWeek.map { Money.string($0.total, currency) } ?? "—",
                caption: current.maxWeek.map { Weeks.rangeLabel($0.start) } ?? "нет данных"
            )
        }
    }

    private func trendTile(_ current: PeriodSummary, _ previous: PeriodSummary) -> KPITile {
        guard previous.average > 0, current.average > 0 else {
            return KPITile(title: "Тренд", value: "—", caption: "мало данных для сравнения")
        }
        let diff = (current.average - previous.average) / previous.average
        let sign = diff > 0 ? "+" : (diff < 0 ? "−" : "")
        let tone: Color = diff > 0.05 ? Palette.warn : (diff < -0.05 ? Palette.calm : Palette.snow)
        return KPITile(
            title: "Тренд",
            value: sign + Money.percent(abs(diff)),
            caption: "к прошлым \(range.title.lowercased())",
            tone: tone
        )
    }

    // MARK: - По месяцам

    private var monthlyChart: some View {
        let months = Weeks.months(purchases, count: range.monthCount)
        return VStack(alignment: .leading, spacing: 14) {
            Text("По месяцам")
                .font(.headline)
                .foregroundStyle(Palette.snow)

            Chart(months) { month in
                AreaMark(
                    x: .value("Месяц", month.start, unit: .month),
                    y: .value("Сумма", month.total)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [Palette.silver.opacity(0.32), Palette.silver.opacity(0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Месяц", month.start, unit: .month),
                    y: .value("Сумма", month.total)
                )
                .interpolationMethod(.catmullRom)
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                .foregroundStyle(Palette.silver)

                PointMark(
                    x: .value("Месяц", month.start, unit: .month),
                    y: .value("Сумма", month.total)
                )
                .symbolSize(26)
                .foregroundStyle(Palette.snow)
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                    AxisGridLine()
                        .foregroundStyle(Color.white.opacity(0.07))
                    AxisValueLabel {
                        Text(Money.compact(value.as(Double.self) ?? 0))
                            .font(.caption2)
                            .foregroundStyle(Palette.mist)
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: months.map(\.start)) { value in
                    AxisValueLabel {
                        Text((value.as(Date.self) ?? .now).formatted(.dateTime.month(.abbreviated).locale(Money.locale)))
                            .font(.caption2)
                            .foregroundStyle(Palette.mist)
                    }
                }
            }
            .environment(\.calendar, Calendar.app)
            .frame(height: 160)
        }
        .glassCard()
    }

    private var empty: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.bar")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Palette.silver)
            Text("Здесь появится статистика")
                .font(.headline)
                .foregroundStyle(Palette.snow)
            Text("Добавьте траты на вкладке «Неделя» — графики и средние посчитаются сами.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(Palette.mist)
        }
        .frame(maxWidth: .infinity)
        .glassCard(padding: 28)
        .padding(.top, 40)
    }
}
