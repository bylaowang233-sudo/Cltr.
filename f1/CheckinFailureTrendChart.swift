import SwiftUI

// MARK: - 近14天积分折线图（XY 轴 · 签到 +1 / 破戒 −2）

private enum ScoreTrendChartMath {
    /// 可见 Y 轴跨度（含端点共 11 个刻度，分度 1）
    static let windowSpan = 10

    /// 规则：分数均在 [0,10] 时固定显示 0…10；超过 10 后整体上移，例如最高分 11 → 2…12。
    static func yAxisBounds(minScore rMin: Int, maxScore rMax: Int) -> (yMin: Int, yMax: Int) {
        if rMin >= 0, rMax <= 10 {
            return (0, 10)
        }
        if rMin >= 0 {
            let yMax = rMax + 1
            let yMin = max(0, yMax - windowSpan)
            return (yMin, yMax)
        }
        var yMin = min(0, rMin)
        var yMax = max(rMax + 1, yMin + windowSpan)
        if yMax < rMax + 1 { yMax = rMax + 1 }
        if yMax - yMin < windowSpan {
            yMin = yMax - windowSpan
        }
        return (yMin, yMax)
    }
}

struct CheckinFailureTrendChart: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    /// 传入的记录应已限定为当前戒断模式（与其它模式隔离）
    let checkins: [CheckinRecord]

    /// 从「14 天窗口的第一天」起按日累计：当日每条签到 +1，每条破戒 −2。
    private var scoreSeries: (days: [Date], cumulative: [Int], yMin: Int, yMax: Int) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let days = (0..<14).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today)
        }.reversed()

        var cumulative: [Int] = []
        var running = 0
        for day in days {
            let dayRecords = checkins.filter { calendar.isDate($0.date, inSameDayAs: day) }
            let positives = dayRecords.filter(\.isPositive).count
            let negatives = dayRecords.filter { !$0.isPositive }.count
            let dayDelta = positives * 1 + negatives * (-2)
            running += dayDelta
            cumulative.append(running)
        }

        let rMin = cumulative.min() ?? 0
        let rMax = cumulative.max() ?? 0
        let bounds = ScoreTrendChartMath.yAxisBounds(minScore: rMin, maxScore: rMax)
        return (Array(days), cumulative, bounds.yMin, bounds.yMax)
    }

    var body: some View {
        let series = scoreSeries
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text("近14天趋势")
                            .font(.subheadline.bold())
                        Text("积分曲线")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(modeAccentColor.opacity(0.12))
                            .foregroundStyle(modeAccentColor)
                            .cornerRadius(999)
                    }
                    Text("签到每次 +1 · 破戒每次 −2（同日多次破戒按条数累计）")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(modeAccentColor)
                        .frame(width: 14, height: 3)
                    Text("累计积分")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            ScoreXYLineChart(
                days: series.days,
                cumulativeScores: series.cumulative,
                yMin: series.yMin,
                yMax: series.yMax,
                accentColor: modeAccentColor
            )
            .frame(height: 220)
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(20)
    }
}

// MARK: - XY 轴折线图

private struct ScoreXYLineChart: View {
    let days: [Date]
    let cumulativeScores: [Int]
    let yMin: Int
    let yMax: Int
    let accentColor: Color

    private let leftAxisWidth: CGFloat = 30
    private let bottomAxisHeight: CGFloat = 22
    private let topPlotPadding: CGFloat = 6
    private let rightPlotPadding: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            let totalW = geo.size.width
            let totalH = geo.size.height
            let plotRect = CGRect(
                x: leftAxisWidth,
                y: topPlotPadding,
                width: max(1, totalW - leftAxisWidth - rightPlotPadding),
                height: max(1, totalH - bottomAxisHeight - topPlotPadding)
            )
            let ySpan = max(1, yMax - yMin)
            let n = max(1, days.count)
            let stepX = plotRect.width / CGFloat(max(1, n - 1))

            ZStack(alignment: .topLeading) {
                // Y 轴刻度与横格线
                ForEach(Array((yMin...yMax).reversed()), id: \.self) { tick in
                    let t = CGFloat(tick - yMin) / CGFloat(ySpan)
                    let y = plotRect.maxY - t * plotRect.height

                    Path { path in
                        path.move(to: CGPoint(x: plotRect.minX, y: y))
                        path.addLine(to: CGPoint(x: plotRect.maxX, y: y))
                    }
                    .stroke(Color.primary.opacity(0.06), lineWidth: 1)

                    Text("\(tick)")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(width: leftAxisWidth - 4, alignment: .trailing)
                        .position(x: (leftAxisWidth - 4) / 2, y: y)
                }

                // Y 轴线
                Path { path in
                    path.move(to: CGPoint(x: plotRect.minX, y: plotRect.minY))
                    path.addLine(to: CGPoint(x: plotRect.minX, y: plotRect.maxY))
                }
                .stroke(Color.primary.opacity(0.25), lineWidth: 1)

                // X 轴线
                Path { path in
                    path.move(to: CGPoint(x: plotRect.minX, y: plotRect.maxY))
                    path.addLine(to: CGPoint(x: plotRect.maxX, y: plotRect.maxY))
                }
                .stroke(Color.primary.opacity(0.25), lineWidth: 1)

                // 折线
                Path { path in
                    for (index, score) in cumulativeScores.enumerated() {
                        let x = plotRect.minX + CGFloat(index) * stepX
                        let t = CGFloat(score - yMin) / CGFloat(ySpan)
                        let y = plotRect.maxY - t * plotRect.height
                        if index == 0 {
                            path.move(to: CGPoint(x: x, y: y))
                        } else {
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                    }
                }
                .stroke(accentColor, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                // 数据点
                ForEach(Array(cumulativeScores.enumerated()), id: \.offset) { index, score in
                    let x = plotRect.minX + CGFloat(index) * stepX
                    let t = CGFloat(score - yMin) / CGFloat(ySpan)
                    let y = plotRect.maxY - t * plotRect.height
                    Circle()
                        .fill(accentColor)
                        .frame(width: 6, height: 6)
                        .overlay(Circle().stroke(Color(uiColor: .systemBackground), lineWidth: 1.5))
                        .position(x: x, y: y)
                }

                // X 轴日期标签（置于绘图区下方）
                ForEach(Array(days.enumerated()), id: \.offset) { index, date in
                    let x = plotRect.minX + CGFloat(index) * stepX
                    Text(xAxisLabel(for: date, index: index))
                        .font(.system(size: 8, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .frame(width: 28)
                        .position(x: x, y: totalH - bottomAxisHeight / 2)
                }
            }
        }
    }

    private func xAxisLabel(for date: Date, index: Int) -> String {
        guard index % 3 == 0 else { return "" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M/d"
        return formatter.string(from: date)
    }
}
