import Foundation
import SwiftData

@main
struct Smoke {
    @MainActor static func main() throws {
        precondition(parseAmount("0.01") == 1 && parseAmount("2.5") == 250)
        precondition(parseAmount("1.001") == nil && parseAmount("-1") == nil)
        precondition(money(-123456) == "-1,234.56")
        var calc = Calculator()
        for key in ["1","2",".","3","+","0",".","0","1","-","2"] { calc.press(key) }
        precondition(calc.result == 1031)
        let date = ISO8601DateFormatter().date(from: "2026-11-30T16:00:00Z")!
        precondition(monthStart(date) == date)
        precondition(monthStart(date.addingTimeInterval(-1)) != date)
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let store = try ModelContainer(for: Wallet.self, Record.self, Budget.self, configurations: config)
        let context = store.mainContext
        context.insert(Wallet("现金", opening: -50))
        context.insert(Budget(month: date, cents: 2000))
        context.insert(Record(date: date, income: false, cents: 1031, category: "餐饮", account: "现金", note: "早餐"))
        context.insert(Record(date: date, income: true, cents: 3000, category: "工资", account: "现金", note: ""))
        try context.save()
        let reader = ModelContext(store)
        let rows = try reader.fetch(FetchDescriptor<Record>())
        let wallets = try reader.fetch(FetchDescriptor<Wallet>())
        let budgets = try reader.fetch(FetchDescriptor<Budget>())
        precondition(rows.total(false) == 1031 && rows.total(true) == 3000)
        precondition(wallets[0].opening + rows.reduce(Int64(0)) { $0 + $1.signed } == 1919)
        precondition(budgets[0].cents - rows.total(false) == 969)
        print("Smoke checks passed")
    }
}
