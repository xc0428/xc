import SwiftUI
import SwiftData

let yellow = Color(red: 1, green: 0.86, blue: 0.29)
let mist = Color(white: 0.96)

@main
struct QingPiaoApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.locale, Locale(identifier: "zh_CN"))
                .environment(\.calendar, calendar)
                .environment(\.timeZone, calendar.timeZone)
                .preferredColorScheme(.light)
                .tint(.black)
        }
        .modelContainer(for: [Record.self, Wallet.self, Budget.self])
    }
}

struct Badge: View {
    let icon: String
    var fill = yellow.opacity(0.36)
    var size: CGFloat = 34
    var body: some View {
        Image(systemName: icon).frame(width: size, height: size).background(fill, in: Circle())
    }
}

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Record.date, order: .reverse) private var records: [Record]
    @Query(sort: \Wallet.name) private var wallets: [Wallet]
    @Query private var budgets: [Budget]
    @State private var tab = 0
    @State private var month = monthStart(Date())
    @State private var adding = false
    @State private var setting = false
    @State private var failed = false

    private var budget: Budget? { budgets.first { $0.month == month } }
    private var monthly: [Record] {
        let end = calendar.date(byAdding: .month, value: 1, to: month)!
        return records.filter { $0.date >= month && $0.date < end }
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(["日常账本","图表","","资产","我的"][tab]).bold()
                .frame(maxWidth: .infinity).frame(height: 46)
                .background(yellow.ignoresSafeArea(edges: .top))
            if tab < 2 {
                HStack {
                    ForEach([-1, 0, 1], id: \.self) { offset in
                        if offset == 0 {
                            Button(labelDate(month) + " ▾") { month = monthStart(Date()) }
                                .accessibilityHint("回到本月")
                        } else {
                            Button {
                                month = calendar.date(byAdding: .month, value: offset, to: month) ?? month
                            } label: {
                                Image(systemName: offset < 0 ? "chevron.left" : "chevron.right")
                                    .frame(width: 44, height: 44)
                            }.accessibilityLabel(offset < 0 ? "上个月" : "下个月")
                        }
                    }
                }.frame(maxWidth: .infinity).background(yellow)
            }
            Group {
                switch tab {
                case 0: Details(rows: monthly, limit: budget?.cents ?? 0, setting: $setting)
                case 1: Reports(rows: monthly)
                case 3: Assets(wallets: wallets, rows: records)
                default: Profile(rows: records, month: month, budget: budget, setting: $setting)
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            HStack(spacing: 0) {
                ForEach(0..<5, id: \.self) { i in
                    Button {
                        if i == 2 { adding = true } else { tab = i }
                    } label: {
                        VStack(spacing: 2) {
                            Badge(icon: ["list.bullet.rectangle","chart.bar","plus","wallet.pass","person"][i],
                                  fill: i == 2 || tab == i ? yellow : .clear, size: i == 2 ? 46 : 30)
                                .font(i == 2 ? .title2 : .body)
                            Text(["明细","图表","记账","资产","我的"][i]).font(.caption)
                        }.frame(maxWidth: .infinity).foregroundStyle(i == 2 || tab == i ? Color.black : .gray)
                    }
                }
            }.padding(.vertical, 4).background(Color.white)
        }
        .background(mist)
        .onAppear {
            do {
                if try context.fetchCount(FetchDescriptor<Wallet>()) == 0 {
                    for name in ["现金","微信零钱","支付宝余额","储蓄卡"] { context.insert(Wallet(name)) }
                    try context.save()
                }
            } catch { context.rollback(); failed = true }
        }
        .alert("账户初始化失败，请重启重试", isPresented: $failed) {}
        .fullScreenCover(isPresented: $adding) {
            Composer(accounts: wallets.map(\.name)) { month = monthStart($0); tab = 0 }
        }
        .sheet(isPresented: $setting) { BudgetForm(month: month, budget: budget) }
    }
}
