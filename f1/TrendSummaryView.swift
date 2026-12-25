import SwiftUI

struct TrendSummaryView: View {
    let checkins: [CheckinRecord]

    private var positiveCount: Int {
        checkins.filter { $0.isPositive }.count
    }

    private var relapseCount: Int {
        checkins.filter { !$0.isPositive }.count
    }

    private var recentTrendText: String {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let last7Days = (0..<7).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today)
        }

        let recentPositive = checkins.filter { record in
            last7Days.contains(where: { calendar.isDate(record.date, inSameDayAs: $0) }) && record.isPositive
        }.count
        let recentRelapse = checkins.filter { record in
            last7Days.contains(where: { calendar.isDate(record.date, inSameDayAs: $0) }) && !record.isPositive
        }.count

        if recentPositive > recentRelapse {
            return "最近更稳了，打卡明显占上风。"
        } else if recentPositive == recentRelapse {
            return "最近起伏差不多，节奏还有调整空间。"
        } else {
            return "最近波动偏大，建议先把高危入口压住。"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("趋势摘要").font(.subheadline.bold())
                Spacer()
                Text("自动分析")
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.12))
                    .foregroundStyle(.orange)
                    .cornerRadius(999)
            }

            HStack(spacing: 12) {
                summaryChip(value: "\(positiveCount)", label: "总打卡", color: .green)
                summaryChip(value: "\(relapseCount)", label: "破戒次数", color: .red)
            }

            Text(recentTrendText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineSpacing(3)
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(18)
    }

    private func summaryChip(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.12))
        .cornerRadius(14)
    }
}
