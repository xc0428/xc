import SwiftUI
import SwiftData

struct Metric: View {
    let title: String
    let value: Int64
    var body: some View {
        VStack(spacing: 6) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(money(value)).font(.title3.bold()).lineLimit(1).minimumScaleFactor(0.5)
        }.frame(maxWidth: .infinity)
    }
}

struct Details: View {
    let rows: [Record]
    let limit: Int64
    @Binding var setting: Bool
    @Environment(\.modelContext) private var context
    @State private var removing: Record?
    @State private var failed = false

    var body: some View {
        let spent = rows.total(false)
        let groups = Dictionary(grouping: rows) { calendar.startOfDay(for: $0.date) }
        VStack(spacing: 0) {
            VStack(spacing: 14) {
                HStack {
                    Metric(title: "月收入（元）", value: rows.total(true))
                    Divider().frame(height: 32)
                    Metric(title: "月支出（元）", value: spent)
                }
                Button { setting = true } label: {
                    HStack {
                        Image(systemName: "wallet.pass")
                        if limit > 0 {
                            Text((spent > limit ? "预算超出 " : "预算剩余 ") + money(abs(limit - spent)))
                            Spacer()
                            ProgressView(value: min(1, Double(spent) / Double(limit))).frame(width: 84)
                        } else {
                            Text("设置本月预算")
                            Spacer()
                        }
                        Image(systemName: "chevron.right")
                    }.font(.subheadline).padding(.horizontal).frame(minHeight: 44)
                        .background(.white.opacity(0.52), in: RoundedRectangle(cornerRadius: 12))
                }
            }.padding(14).background(yellow)
            if rows.isEmpty {
                ContentUnavailableView("这个月还没有流水", systemImage: "book.closed", description: Text("点下方 ＋ 记一笔"))
            } else {
                List {
                    ForEach(groups.keys.sorted(by: >), id: \.self) { day in
                        let items = groups[day] ?? []
                        Section {
                            ForEach(items) { item in
                                HStack {
                                    Badge(icon: symbol(item.category))
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.category)
                                        Text([item.account, item.note].filter { !$0.isEmpty }.joined(separator: " · "))
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Text((item.income ? "+" : "") + money(item.signed))
                                        .foregroundStyle(item.income ? Color.green : .primary)
                                        .bold().layoutPriority(1).minimumScaleFactor(0.6).lineLimit(1)
                                }.swipeActions {
                                    Button("删除", role: .destructive) { removing = item }
                                }
                            }
                        } header: {
                            HStack {
                                Text(labelDate(day, "M月d日 EEEE"))
                                Spacer()
                                Text("收入 " + money(items.total(true)) + "  支出 " + money(items.total(false)))
                            }.font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }.listStyle(.plain)
            }
        }
        .confirmationDialog("删除这笔流水？", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible, presenting: removing) { item in
            Button("删除", role: .destructive) {
                context.delete(item)
                do { try context.save() } catch { context.rollback(); failed = true }
            }
        }
        .alert("删除失败，请重试", isPresented: $failed) {}
    }
}
