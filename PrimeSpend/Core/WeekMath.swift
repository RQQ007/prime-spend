import Foundation

extension Calendar {
    /// Неделя с понедельника, как принято в России.
    static let app: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "ru_RU")
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        calendar.timeZone = .current
        return calendar
    }()
}

struct WeekBucket: Identifiable, Hashable {
    let start: Date
    var total: Double
    var count: Int

    var id: Date { start }
    var isEmpty: Bool { count == 0 }
}

struct MonthBucket: Identifiable {
    let start: Date
    var total: Double

    var id: Date { start }
}

struct WeekGroup: Identifiable {
    let start: Date
    let items: [Purchase]

    var id: Date { start }
    var total: Double { items.reduce(0) { $0 + $1.amount } }
}

enum Weeks {
    static func start(of date: Date) -> Date {
        Calendar.app.dateInterval(of: .weekOfYear, for: date)?.start
            ?? Calendar.app.startOfDay(for: date)
    }

    /// «14 – 20 дек.» или «28 нояб. – 4 дек.»
    static func rangeLabel(_ start: Date) -> String {
        let calendar = Calendar.app
        let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
        let style = Date.FormatStyle(locale: Money.locale, calendar: calendar)
        let endText = end.formatted(style.day().month(.abbreviated))
        if calendar.isDate(start, equalTo: end, toGranularity: .month) {
            return "\(start.formatted(style.day())) – \(endText)"
        }
        return "\(start.formatted(style.day().month(.abbreviated))) – \(endText)"
    }

    /// Последние `count` недель, заканчивая текущей. От старых к новым, пустые недели тоже есть.
    static func buckets(_ purchases: [Purchase], count: Int, now: Date = .now) -> [WeekBucket] {
        let calendar = Calendar.app
        let current = start(of: now)
        var map: [Date: WeekBucket] = [:]
        for offset in 0..<max(count, 1) {
            guard let weekStart = calendar.date(byAdding: .weekOfYear, value: -offset, to: current) else { continue }
            map[weekStart] = WeekBucket(start: weekStart, total: 0, count: 0)
        }
        for purchase in purchases {
            let key = start(of: purchase.date)
            guard var bucket = map[key] else { continue }
            bucket.total += purchase.amount
            bucket.count += 1
            map[key] = bucket
        }
        return map.values.sorted { $0.start < $1.start }
    }

    /// Последние `count` месяцев, от старых к новым.
    static func months(_ purchases: [Purchase], count: Int, now: Date = .now) -> [MonthBucket] {
        let calendar = Calendar.app
        guard let current = calendar.dateInterval(of: .month, for: now)?.start else { return [] }
        var map: [Date: Double] = [:]
        for offset in 0..<max(count, 1) {
            if let monthStart = calendar.date(byAdding: .month, value: -offset, to: current) {
                map[monthStart] = 0
            }
        }
        for purchase in purchases {
            guard let key = calendar.dateInterval(of: .month, for: purchase.date)?.start,
                  map[key] != nil else { continue }
            map[key, default: 0] += purchase.amount
        }
        return map
            .map { MonthBucket(start: $0.key, total: $0.value) }
            .sorted { $0.start < $1.start }
    }

    static func groups(_ purchases: [Purchase]) -> [WeekGroup] {
        let dict = Dictionary(grouping: purchases) { start(of: $0.date) }
        return dict.keys.sorted(by: >).map { key in
            WeekGroup(start: key, items: (dict[key] ?? []).sorted { $0.date > $1.date })
        }
    }
}

/// Сводка за период из нескольких недель.
struct PeriodSummary {
    let weeks: [WeekBucket]

    var total: Double { weeks.reduce(0) { $0 + $1.total } }
    var purchaseCount: Int { weeks.reduce(0) { $0 + $1.count } }
    var activeWeeks: [WeekBucket] { weeks.filter { !$0.isEmpty } }

    /// Среднее по неделям, в которые что-то покупали.
    var average: Double {
        let active = activeWeeks
        return active.isEmpty ? 0 : total / Double(active.count)
    }

    var averageCheck: Double {
        purchaseCount == 0 ? 0 : total / Double(purchaseCount)
    }

    var maxWeek: WeekBucket? { activeWeeks.max { $0.total < $1.total } }
}
