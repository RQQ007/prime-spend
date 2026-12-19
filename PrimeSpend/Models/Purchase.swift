import Foundation
import SwiftData

/// Одна запись о тратах на продукты.
/// Значения по умолчанию у всех полей — чтобы позже можно было включить синхронизацию через iCloud.
@Model
final class Purchase {
    var amount: Double = 0
    var date: Date = Date.now
    var note: String = ""
    var createdAt: Date = Date.now

    init(amount: Double, date: Date, note: String = "") {
        self.amount = amount
        self.date = date
        self.note = note
        self.createdAt = .now
    }
}

/// Что открываем в редакторе: новую запись или существующую.
enum EditorTarget: Identifiable {
    case new
    case edit(Purchase)

    var id: String {
        switch self {
        case .new: "new"
        case .edit(let purchase): String(describing: purchase.persistentModelID)
        }
    }

    var isEditing: Bool {
        switch self {
        case .new: false
        case .edit: true
        }
    }
}
