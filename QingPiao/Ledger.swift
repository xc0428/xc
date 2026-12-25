import Foundation
import SwiftData

@Model
final class Record {
    @Attribute(.unique) var id: UUID
    var date: Date
    var income: Bool
    var cents: Int64
    var category: String
    var account: String
    var note: String

    init(date: Date, income: Bool, cents: Int64, category: String, account: String, note: String) {
        self.id = UUID()
        self.date = date
        self.income = income
        self.cents = cents
        self.category = category
        self.account = account
        self.note = note
    }

    var signed: Int64 { income ? cents : -cents }
}

@Model
final class Wallet {
    @Attribute(.unique) var name: String
    var opening: Int64
    init(_ name: String, opening: Int64 = 0) {
        self.name = name
        self.opening = opening
    }
}

@Model
final class Budget {
    @Attribute(.unique) var month: Date
    var cents: Int64
    init(month: Date, cents: Int64) {
        self.month = month
        self.cents = cents
    }
}

let calendar: Calendar = {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    cal.locale = Locale(identifier: "zh_CN")
    return cal
}()

func monthStart(_ date: Date) -> Date {
    calendar.dateInterval(of: .month, for: date)!.start
}

func labelDate(_ date: Date, _ pattern: String = "yyyy年M月") -> String {
    let formatter = DateFormatter()
    formatter.locale = calendar.locale
    formatter.calendar = calendar
    formatter.timeZone = calendar.timeZone
    formatter.dateFormat = pattern
    return formatter.string(from: date)
}

func money(_ cents: Int64) -> String {
    let n = cents.magnitude
    let whole = (n / 100).formatted(.number.locale(Locale(identifier: "en_US")))
    return (cents < 0 ? "-" : "") + whole + String(format: ".%02d", Int(n % 100))
}

func parseAmount(_ text: String) -> Int64? {
    let parts = text.components(separatedBy: ".")
    guard parts.count <= 2, !parts[0].isEmpty, parts[0].count <= 9,
          parts.allSatisfy({ $0.allSatisfy { "0123456789".contains($0) } }) else { return nil }
    let fraction = parts.count == 2 ? parts[1] : ""
    guard fraction.count <= 2 else { return nil }
    return Int64(parts[0] + String((fraction + "00").prefix(2)))
}

extension Array where Element == Record {
    func total(_ income: Bool) -> Int64 {
        reduce(0) { $0 + ($1.income == income ? $1.cents : 0) }
    }
}

let expenses = ["餐饮","交通","购物","咖啡","娱乐","住房","医疗","学习","服饰","旅行","通讯","其他"]
let incomes = ["工资","奖金","兼职","理财","红包","其他"]
func symbol(_ category: String) -> String {
    let icons = ["fork.knife","bus","bag","cup.and.saucer","gamecontroller","house","cross.case",
                 "book","tshirt","airplane","phone","ellipsis","wallet.pass","star","briefcase",
                 "chart.line.uptrend.xyaxis","gift","ellipsis"]
    return icons[(expenses + incomes).firstIndex(of: category) ?? 11]
}

struct Calculator {
    var input = ""
    var left: Int64?
    var op = ""
    var display: String {
        (left.map { money($0) + " " + op + " " } ?? "") + (input.isEmpty ? "0" : input)
    }
    var result: Int64? {
        guard let n = parseAmount(input) else { return nil }
        let value = (left ?? 0) + (op == "-" ? -n : n)
        return abs(value) <= 99_999_999_999 ? value : nil
    }
    mutating func press(_ key: String) {
        switch key {
        case "⌫":
            if !input.isEmpty { input.removeLast() }
            else if let previous = left {
                input = money(previous).replacingOccurrences(of: ",", with: "")
                left = nil
                op = ""
            }
        case "+", "-":
            if input.isEmpty && left != nil { op = key; return }
            guard let n = result, n >= 0 else { return }
            left = n
            op = key
            input = ""
        default:
            let next = input.isEmpty && key == "." ? "0." : input + key
            if parseAmount(next) != nil { input = next }
        }
    }
}

