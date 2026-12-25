import SwiftUI
import SwiftData

struct Composer: View {
    let accounts: [String]
    let saved: (Date) -> Void
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var income = false
    @State private var category = expenses[0]
    @State private var date = Date()
    @State private var account = ""
    @State private var note = ""
    @State private var calc = Calculator()
    @State private var error = ""
    @State private var picking = false
    @FocusState private var typing: Bool
    @AppStorage("lastWallet") private var recent = ""
    @AppStorage("lastExpense") private var expense = "餐饮"
    @AppStorage("lastIncome") private var earning = "工资"

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.left").frame(width: 44, height: 44)
                }.accessibilityLabel("取消")
                Spacer()
                ForEach([false,true], id: \.self) { value in
                    Button(value ? "收入" : "支出") {
                        income = value
                        category = value ? earning : expense
                    }.frame(width: 72, height: 46)
                        .fontWeight(value == income ? .bold : .regular)
                        .overlay(alignment: .bottom) {
                            if value == income { Capsule().frame(width: 36, height: 3) }
                        }
                }
                Spacer()
                Color.clear.frame(width: 44, height: 1)
            }.background(yellow.ignoresSafeArea(edges: .top))
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 16) {
                    ForEach(income ? incomes : expenses, id: \.self) { item in
                        Button { category = item; typing = false } label: {
                            VStack {
                                Badge(icon: symbol(item), fill: item == category ? yellow : mist, size: 46)
                                Text(item).font(.subheadline)
                            }
                        }.accessibilityAddTraits(item == category ? .isSelected : [])
                    }
                }.padding()
            }.scrollDismissesKeyboard(.immediately)
            Divider()
            HStack {
                Badge(icon: symbol(category), fill: yellow)
                Text(category).fixedSize()
                Spacer()
                Text("¥ " + calc.display).font(.title.bold()).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.42)
            }.padding(.horizontal).frame(minHeight: 58)
            Divider()
            HStack {
                TextField("✎ 添加备注", text: $note).focused($typing).submitLabel(.done)
                Button(labelDate(date, "M月d日")) { typing = false; picking = true }
                Divider().frame(height: 18)
                Menu {
                    ForEach(accounts, id: \.self) { name in Button(name) { account = name } }
                } label: {
                    Label(account, systemImage: "wallet.pass").lineLimit(1)
                }.frame(maxWidth: 130)
                if typing { Button("收起") { typing = false } }
            }.padding(.horizontal).font(.subheadline).frame(minHeight: 48)
            if !typing { keypad }
        }
        .background(Color.white)
        .onAppear {
            category = expense
            account = accounts.contains(recent) ? recent : accounts.first ?? ""
        }
        .sheet(isPresented: $picking) {
            VStack {
                DatePicker("日期", selection: $date, displayedComponents: .date).datePickerStyle(.graphical)
                Button("确定") { picking = false }.padding()
            }.padding().presentationDetents([.medium, .large])
        }
        .alert("无法入账", isPresented: Binding(get: { !error.isEmpty }, set: { if !$0 { error = "" } })) {
            Button("知道了") { error = "" }
        } message: { Text(error) }
    }

    private var keypad: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 4), spacing: 4) {
            ForEach(["7","8","9","⌫","4","5","6","+","1","2","3","-",".","0","00","完成"], id: \.self) { key in
                Button {
                    if key == "完成" { save() } else { calc.press(key) }
                } label: {
                    Text(key).font(key == "完成" ? .headline : .title2)
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .background(key == "完成" ? yellow : (["⌫","+","-"].contains(key) ? Color(white: 0.90) : .white),
                                    in: RoundedRectangle(cornerRadius: 7))
                }
            }
        }.padding(5).background(mist.ignoresSafeArea(edges: .bottom))
    }

    private func save() {
        guard let n = calc.result, n > 0 else { error = "请输入有效正金额，最多九位整数、两位小数"; return }
        guard accounts.contains(account) else { error = "请选择账户"; return }
        context.insert(Record(date: date, income: income, cents: n, category: category, account: account, note: note))
        do {
            try context.save()
            recent = account
            if income { earning = category } else { expense = category }
            calc = Calculator()
            saved(date)
            dismiss()
        } catch let saveError { _ = saveError; context.rollback(); error = "保存失败，请重试" }
    }
}
