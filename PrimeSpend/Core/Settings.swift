import Foundation

enum Keys {
    static let currency = "currency"
    static let budget = "weeklyBudget"
}

enum AppCurrency: String, CaseIterable, Identifiable {
    case rub = "RUB"
    case usd = "USD"
    case eur = "EUR"
    case kzt = "KZT"
    case byn = "BYN"
    case uah = "UAH"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .rub: "₽"
        case .usd: "$"
        case .eur: "€"
        case .kzt: "₸"
        case .byn: "Br"
        case .uah: "₴"
        }
    }

    var title: String {
        switch self {
        case .rub: "Российский рубль"
        case .usd: "Доллар США"
        case .eur: "Евро"
        case .kzt: "Казахстанский тенге"
        case .byn: "Белорусский рубль"
        case .uah: "Гривна"
        }
    }
}

enum Money {
    static let locale = Locale(identifier: "ru_RU")

    static func string(_ value: Double, _ code: String, fraction: Bool = false) -> String {
        value.formatted(
            .currency(code: code)
                .locale(locale)
                .precision(.fractionLength(fraction ? 0...2 : 0...0))
        )
    }

    /// Короткая подпись для осей графика: «4,8 тыс.»
    static func compact(_ value: Double) -> String {
        value.formatted(.number.notation(.compactName).locale(locale))
    }

    static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)).locale(locale))
    }
}

enum RU {
    /// plural(5, ("неделя", "недели", "недель")) → «недель»
    static func plural(_ n: Int, _ forms: (String, String, String)) -> String {
        let n10 = n % 10
        let n100 = n % 100
        if n10 == 1 && n100 != 11 { return forms.0 }
        if (2...4).contains(n10) && !(12...14).contains(n100) { return forms.1 }
        return forms.2
    }
}
