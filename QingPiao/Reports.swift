import SwiftUI
import Charts

private struct Slice: Identifiable {
    let id: String
    let amount: Int64
    let color: Color
}

struct Reports: View {
    let rows: [Record]
    @State private var income = false

    private var slices: [Slice] {
        let colors: [Color] = [yellow, .orange, .mint, .blue, .purple, .pink, .teal, .indigo, .cyan, .brown, .green, .gray]
        let grouped = Dictionary(grouping: rows.filter { $0.income == income }, by: \.category)
        let totals = grouped.mapValues { $0.total(income) }
        let sorted = totals.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
        return sorted.enumerated().map { index, pair in
            Slice(id: pair.key, amount: pair.value, color: colors[index % colors.count])
        }
    }

    var body: some View {
        let data = slices
        let total = rows.total(income)
        VStack(spacing: 0) {
            Picker("收支", selection: $income) {
                Text("支出").tag(false)
                Text("收入").tag(true)
            }.pickerStyle(.segmented).frame(width: 180).padding(.bottom, 12)
                .frame(maxWidth: .infinity).background(yellow)
            if data.isEmpty {
                ContentUnavailableView(income ? "本月暂无收入" : "本月暂无支出", systemImage: "chart.pie")
            } else {
                ScrollView {
                    Chart(data) { item in
                        SectorMark(angle: .value("分", Double(item.amount)), innerRadius: .ratio(0.73), angularInset: 0.8)
                            .foregroundStyle(item.color)
                            .accessibilityLabel(Text(item.id))
                            .accessibilityValue(Text(money(item.amount) + "元"))
                    }.frame(height: 226)
                        .overlay {
                            Metric(title: income ? "本月收入（元）" : "本月支出（元）", value: total).frame(width: 142)
                        }.padding()
                    HStack {
                        Text("分类排行").bold()
                        Spacer()
                        Text("金额 / 占比").foregroundStyle(.secondary)
                    }.font(.subheadline).padding(12).background(mist)
                    ForEach(data) { item in
                        HStack {
                            Circle().fill(item.color).frame(width: 10, height: 10)
                            Text(item.id)
                            ProgressView(value: Double(item.amount) / Double(data[0].amount)).tint(item.color)
                            Text(money(item.amount)).bold().layoutPriority(1)
                            Text(String(format: "%.1f%%", Double(item.amount) * 100 / Double(total)))
                                .font(.caption).foregroundStyle(.secondary).frame(width: 56)
                        }.padding(.horizontal).frame(minHeight: 44)
                    }
                }.background(Color.white)
            }
        }
    }
}
