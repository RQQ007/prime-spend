import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Purchase.date, order: .reverse) private var purchases: [Purchase]
    @AppStorage(Keys.currency) private var currency = AppCurrency.kzt.rawValue
    @AppStorage(Keys.budget) private var budget: Double = 0

    @State private var editor: EditorTarget?
    @State private var showSettings = false

    var body: some View {
        let weeks = Weeks.buckets(purchases, count: 8)
        let thisWeek = weeks.last ?? WeekBucket(start: Weeks.start(of: .now), total: 0, count: 0)
        let past = PeriodSummary(weeks: Array(weeks.dropLast()))
        let items = purchases.filter { Weeks.start(of: $0.date) == thisWeek.start }

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero(thisWeek, average: past.average)
                    trend(weeks, highlight: thisWeek.start, average: past.average)
                    list(items)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .background(GraphiteBackground())
            .navigationTitle("Продукты")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Настройки", systemImage: "slider.horizontal.3") {
                        showSettings = true
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { addButton }
            .sheet(item: $editor) { target in
                PurchaseEditor(target: target)
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet()
            }
        }
    }

    // MARK: - Блоки

    private func hero(_ week: WeekBucket, average: Double) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Эта неделя")
                    .font(.subheadline.weight(.medium))
                Spacer()
                Text(Weeks.rangeLabel(week.start))
                    .font(.subheadline)
            }
            .foregroundStyle(Palette.mist)

            Text(Money.string(week.total, currency))
                .font(.system(size: 54, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Palette.snow)
                .contentTransition(.numericText(value: week.total))
                .lineLimit(1)
                .minimumScaleFactor(0.5)

            comparison(week, average: average)

            if budget > 0 {
                BudgetBar(spent: week.total, budget: budget, currency: currency)
                    .padding(.top, 2)
            }
        }
        .glassCard(radius: 32, padding: 22)
        .animation(.snappy, value: week.total)
    }

    @ViewBuilder
    private func comparison(_ week: WeekBucket, average: Double) -> some View {
        if average > 0 && !week.isEmpty {
            let diff = (week.total - average) / average
            HStack(spacing: 6) {
                Image(systemName: diff > 0 ? "arrow.up.right" : "arrow.down.right")
                Text("\(Money.percent(abs(diff))) \(diff > 0 ? "больше" : "меньше") среднего · \(Money.string(average, currency))")
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(diff > 0.1 ? Palette.warn : Palette.calm)
        } else if average > 0 {
            Text("В среднем за неделю — \(Money.string(average, currency))")
                .font(.footnote)
                .foregroundStyle(Palette.mist)
        } else {
            Text("Внесите первую покупку — статистика построится сама")
                .font(.footnote)
                .foregroundStyle(Palette.mist)
        }
    }

    private func trend(_ weeks: [WeekBucket], highlight: Date, average: Double) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("8 недель")
                    .font(.headline)
                    .foregroundStyle(Palette.snow)
                Spacer()
                if average > 0 {
                    Text("ср. \(Money.string(average, currency))")
                        .font(.footnote.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(Palette.mist)
                }
            }
            WeekBars(weeks: weeks, highlight: highlight)
                .frame(height: 130)
        }
        .glassCard()
    }

    private func list(_ items: [Purchase]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Покупки недели")
                .font(.headline)
                .foregroundStyle(Palette.snow)
                .padding(.horizontal, 4)
                .padding(.top, 4)

            if items.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "plus.circle")
                        .font(.title3)
                    Text("На этой неделе пока пусто")
                        .font(.subheadline)
                }
                .foregroundStyle(Palette.mist)
                .glassCard(radius: 22, padding: 18)
            } else {
                GlassEffectContainer(spacing: 8) {
                    VStack(spacing: 8) {
                        ForEach(items) { purchase in
                            Button {
                                editor = .edit(purchase)
                            } label: {
                                PurchaseRow(purchase: purchase, currency: currency)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Удалить", systemImage: "trash", role: .destructive) {
                                    withAnimation(.snappy) { context.delete(purchase) }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var addButton: some View {
        Button {
            editor = .new
        } label: {
            Label("Добавить траты", systemImage: "plus")
                .font(.headline)
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.glassProminent)
        .tint(Palette.silver)
        .controlSize(.large)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .sensoryFeedback(.impact(weight: .light), trigger: editor?.id)
    }
}
