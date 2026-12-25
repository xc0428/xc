import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct Profile: View {
    let rows: [Record]
    let month: Date
    let budget: Budget?
    @Binding var setting: Bool
    @State private var exporting = false
    @State private var document: LedgerCSV?
    @State private var failed = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Image(systemName: "book.closed").font(.largeTitle)
                VStack(alignment: .leading, spacing: 6) {
                    Text("日常账本").font(.headline)
                    Text("人民币 · " + labelDate(month)).foregroundStyle(.secondary)
                }
                Spacer()
            }.padding(20).background(.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 16))
                .padding().background(yellow)
            List {
                Button { setting = true } label: {
                    HStack {
                        Badge(icon: "wallet.pass")
                        Text("月预算")
                        Spacer()
                        Text(budget.map { money($0.cents) } ?? "未设置").foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                    }
                }
                Section {
                    Button {
                        document = LedgerCSV(rows: rows)
                        exporting = true
                    } label: {
                        HStack {
                            Badge(icon: "square.and.arrow.up")
                            Text("导出全部流水 CSV")
                        }
                    }
                } footer: {
                    Text("账本仅保存在本机。导出文件包含明文财务信息，请妥善保管。")
                }
            }.listStyle(.plain)
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .commaSeparatedText, defaultFilename: "轻票流水") { result in
            if case .failure = result { failed = true }
            document = nil
        }
        .alert("导出失败，请重试", isPresented: $failed) {}
    }
}

struct BudgetForm: View {
    let month: Date
    let budget: Budget?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var amount = ""
    @State private var error = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("月预算（元，输入 0 取消预算）") {
                    TextField("0.00", text: $amount).keyboardType(.decimalPad)
                }
                if !error.isEmpty { Text(error).foregroundStyle(.red) }
            }.navigationTitle(labelDate(month))
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("保存") { save() } }
                }
        }.onAppear { amount = budget.map { money($0.cents).replacingOccurrences(of: ",", with: "") } ?? "" }
    }

    private func save() {
        guard let n = parseAmount(amount) else { error = "请输入有效金额"; return }
        if let budget {
            if n == 0 { context.delete(budget) } else { budget.cents = n }
        } else if n > 0 { context.insert(Budget(month: month, cents: n)) }
        do { try context.save(); dismiss() } catch let saveError { _ = saveError; context.rollback(); error = "保存失败" }
    }
}

private struct LedgerCSV: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }
    let data: Data

    init(rows: [Record]) {
        func quote(_ text: String) -> String {
            let first = text.trimmingCharacters(in: .whitespacesAndNewlines).first
            let prefix = first.map { "=+-@".contains($0) } == true ? "'" : ""
            return "\"" + prefix + text.replacingOccurrences(of: "\"", with: "\"\"") + "\""
        }
        var csv = "\u{FEFF}日期,方向,金额（元）,分类,账户,备注\r\n"
        for row in rows {
            let fields = [labelDate(row.date, "yyyy-MM-dd HH:mm:ss"), row.income ? "收入" : "支出",
                          money(row.cents).replacingOccurrences(of: ",", with: ""),
                          row.category, row.account, row.note]
            csv += fields.map(quote).joined(separator: ",") + "\r\n"
        }
        data = Data(csv.utf8)
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
