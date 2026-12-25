import SwiftUI
import SwiftData

struct Assets: View {
    let wallets: [Wallet]
    let rows: [Record]
    @State private var editing: Wallet?
    @State private var adding = false

    var body: some View {
        let changes = Dictionary(grouping: rows, by: \.account).mapValues { $0.reduce(Int64(0)) { $0 + $1.signed } }
        let balances = wallets.map { $0.opening + (changes[$0.name] ?? 0) }
        let assets = balances.filter { $0 > 0 }.reduce(0, +)
        let debts = balances.filter { $0 < 0 }.reduce(0, +)
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                Text("净资产（元）").font(.subheadline)
                Text(money(assets + debts)).font(.largeTitle.bold()).lineLimit(1).minimumScaleFactor(0.5)
                HStack {
                    Metric(title: "总资产", value: assets)
                    Divider().frame(height: 32)
                    Metric(title: "总负债", value: -debts)
                }
            }.padding().background(yellow)
            List {
                Section("全部账户") {
                    ForEach(wallets) { wallet in
                        Button { editing = wallet } label: {
                            HStack {
                                Badge(icon: "wallet.pass")
                                Text(wallet.name)
                                Spacer()
                                Text(money(wallet.opening + (changes[wallet.name] ?? 0))).bold()
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Button { adding = true } label: { Label("添加账户", systemImage: "plus.circle") }
            }.listStyle(.plain)
        }
        .sheet(item: $editing) { WalletForm(wallet: $0) }
        .sheet(isPresented: $adding) { WalletForm(wallet: nil) }
    }
}

private struct WalletForm: View {
    let wallet: Wallet?
    @Query private var wallets: [Wallet]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var name = ""
    @State private var amount = ""
    @State private var debt = false
    @State private var error = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("账户名称", text: $name).disabled(wallet != nil)
                Section("期初余额（元，不含已记流水）") {
                    TextField("0.00", text: $amount).keyboardType(.decimalPad)
                    Toggle("期初为欠款", isOn: $debt)
                }
                if !error.isEmpty { Text(error).foregroundStyle(.red) }
            }.navigationTitle(wallet == nil ? "添加账户" : "设置期初余额")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("保存") { save() } }
                }
        }.onAppear {
            if let wallet {
                name = wallet.name
                amount = money(abs(wallet.opening)).replacingOccurrences(of: ",", with: "")
                debt = wallet.opening < 0
            }
        }
    }

    private func save() {
        let key = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty, wallet != nil || !wallets.contains(where: { $0.name == key }) else {
            error = "请输入未使用的账户名"; return
        }
        guard let value = parseAmount(amount.isEmpty ? "0" : amount) else { error = "金额格式错误"; return }
        let opening = debt ? -value : value
        if let wallet { wallet.opening = opening }
        else { context.insert(Wallet(key, opening: opening)) }
        do { try context.save(); dismiss() } catch let saveError { _ = saveError; context.rollback(); error = "保存失败" }
    }
}
