import SwiftUI
import SwiftData

struct ProgressScreenView: View {
    @EnvironmentObject private var app: AppViewModel
    @Environment(\.modeAccentColor) private var modeAccentColor
    @Query(sort: \CheckinRecord.date, order: .forward) private var checkins: [CheckinRecord]
    @StateObject private var vm = ProgressViewModel()
    @State private var showPurchaseConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("战绩面板").font(.title2.bold())
                    Text("查看你的累计成果和阶段成就").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 12) {
                    Text("成就模式").font(.headline.bold())
                    AchievementSummaryCard(
                        currentStreak: calendarStreakDays,
                        totalCheckins: totalPositiveCheckins,
                        totalRelapses: totalRelapses,
                        level: app.level,
                        coin: app.coin,
                        protectionCards: app.protectionCards
                    )
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("数据趋势").font(.headline.bold())
                        Spacer()
                        Text("近14天")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(modeAccentColor.opacity(0.12))
                            .foregroundStyle(modeAccentColor)
                            .cornerRadius(999)
                    }
                    CheckinFailureTrendChart(checkins: modeCheckins)
                    TrendSummaryView(checkins: modeCheckins)
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("金币商店").font(.headline.bold())
                            Text("保护卡售价 80 金币").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("购买保护卡") {
                            showPurchaseConfirm = true
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    HStack(spacing: 12) {
                        statChip(value: "\(app.coin)", label: "金币", color: .yellow)
                        statChip(value: "\(app.protectionCards)", label: "保护卡", color: .blue)
                    }
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 12) {
                    Text("\(app.modeConfig.title)荣耀殿堂").font(.headline.bold())
                    ForEach(vm.milestones) { milestone in
                        ProgressScreenMilestoneRowView(days: calendarStreakDays, milestone: milestone)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .navigationTitle("战绩")
        .alert("购买保护卡", isPresented: $showPurchaseConfirm) {
            Button("取消", role: .cancel) {}
            Button("确认购买") {
                if !app.purchaseProtectionCard() {
                    app.showToast("金币不足，无法购买")
                }
            }
        } message: {
            Text("将消耗 80 金币购买 1 张保护卡。保护卡可抵消一次失败清零。")
        }
    }

    private var modeCheckins: [CheckinRecord] {
        checkins.filter { $0.belongsTo(mode: app.mode) }
    }

    private var calendarStreakDays: Int {
        CheckinStreakCalculator.consecutivePositiveStreak(records: modeCheckins)
    }

    private var totalPositiveCheckins: Int {
        modeCheckins.filter { $0.isPositive }.count
    }

    private var totalRelapses: Int {
        modeCheckins.filter { !$0.isPositive }.count
    }

    private func statChip(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(color.opacity(0.12))
        .cornerRadius(14)
    }
}

private struct ProgressScreenMilestoneRowView: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let days: Int
    let milestone: MilestoneItem

    private var progress: Double {
        min(Double(days) / Double(max(milestone.targetDays, 1)), 1.0)
    }

    var body: some View {
        HStack(spacing: 14) {
            Text("🏁")
                .font(.title3)
                .frame(width: 44, height: 44)
                .background(.thinMaterial)
                .cornerRadius(14)

            VStack(alignment: .leading, spacing: 4) {
                Text(milestone.title).font(.subheadline.bold())
                Text(milestone.humor).font(.caption2).foregroundStyle(modeAccentColor)
                Text(milestone.subtitle).font(.caption2).foregroundStyle(.secondary)
                ProgressView(value: progress)
            }

            Spacer()

            Text("\(days)/\(milestone.targetDays)")
                .font(.caption.bold())
                .foregroundStyle(.blue)
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(18)
    }
}

private struct AchievementSummaryCard: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let currentStreak: Int
    let totalCheckins: Int
    let totalRelapses: Int
    let level: Int
    let coin: Int
    let protectionCards: Int

    private var achievementTitle: String {
        switch currentStreak {
        case 0: return "重启阶段"
        case 1..<3: return "起步阶段"
        case 3..<7: return "稳定起步"
        case 7..<14: return "连续进阶"
        case 14..<30: return "节奏成型"
        case 30..<90: return "长期坚持"
        default: return "高阶自律"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(achievementTitle)
                        .font(.headline.bold())
                    Text("当前连续天数 \(currentStreak) 天")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("Lv.\(level)")
                    .font(.title3.bold())
                    .foregroundStyle(modeAccentColor)
            }

            HStack(spacing: 12) {
                metricCard(value: "\(currentStreak)", label: "连续天数", color: modeAccentColor)
                metricCard(value: "\(totalCheckins)", label: "总打卡", color: .green)
                metricCard(value: "\(totalRelapses)", label: "破戒次数", color: .red)
                metricCard(value: "\(coin)", label: "金币", color: .yellow)
            }

            HStack(spacing: 12) {
                metricCard(value: "\(protectionCards)", label: "保护卡", color: .blue)
                metricCard(value: totalCheckins + totalRelapses == 0 ? "0%" : "\(Int(Double(totalCheckins) / Double(totalCheckins + totalRelapses) * 100))%", label: "打卡占比", color: .mint)
            }

            Text("根据当前连续表现自动分级，越稳定成就越高。")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(20)
    }

    private func metricCard(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(color.opacity(0.12))
        .cornerRadius(14)
    }
}

private struct FailureLogRow: View {
    let log: FailureLogEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(log.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(log.reason)
                    .font(.caption.bold())
            }
            HStack(spacing: 8) {
                Text("清零前 streak: \(log.streakBeforeReset)")
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.red.opacity(0.12))
                    .cornerRadius(8)
                Text("金币变化: \(log.coinDelta)")
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.yellow.opacity(0.12))
                    .cornerRadius(8)
                Spacer()
            }
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(16)
    }
}
