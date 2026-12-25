import SwiftUI
import SwiftData

struct HomeView: View {
    @EnvironmentObject private var app: AppViewModel
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CheckinRecord.date, order: .reverse) private var checkins: [CheckinRecord]
    @StateObject private var vm = HomeViewModel()
    @State private var showRelapseConfirm = false
    @State private var showModeYuanAssistant = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading) {
                        Text(app.modeConfig.title)
                            .font(.title2.bold())
                            .foregroundStyle(.primary)
                        Text(streakText)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 6) {
                        Text("J工作室出品")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(app.modeAccentColor)
                        Button {
                            var transaction = Transaction()
                            transaction.disablesAnimations = true
                            withTransaction(transaction) {
                                MagazineCozeWebWarmup.prefetch(for: app.mode)
                                showModeYuanAssistant = true
                            }
                        } label: {
                            Image(systemName: app.modeConfig.icon)
                                .font(.title)
                                .imageScale(.large)
                                .foregroundStyle(app.modeAccentColor)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("YUAN 助手")
                        .accessibilityHint("打开当前模式对应的扣子对话页")
                    }
                }
                .padding(.horizontal)

                StreakRingView(days: currentStreakDays, goal: app.ringGoalDays)

                HStack(spacing: 12) {
                    let canPositive = app.canPositiveCheckinToday(context: modelContext)
                    Button {
                        app.handlePositiveCheckin(context: modelContext)
                    } label: {
                        ActionButtonLabel(
                            title: app.modeConfig.startButtonText,
                            subtitle: positiveCheckinSubtitle,
                            systemImage: "checkmark.circle.fill",
                            background: LinearGradient(colors: [app.modeAccentColor.opacity(0.88), app.modeAccentColor.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(!canPositive)
                    .opacity(canPositive ? 1 : 0.55)

                    Button {
                        showRelapseConfirm = true
                    } label: {
                        ActionButtonLabel(title: app.modeConfig.relapseText, subtitle: "当天清零", systemImage: "xmark.circle.fill", background: LinearGradient(colors: [.red.opacity(0.88), .orange.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    }
                }
                .padding(.horizontal)

                QuickStatsView(accentColor: app.modeAccentColor, days: currentStreakDays, level: app.level, taskCount: app.taskCount, coin: app.coin, protectionCards: app.protectionCards)

                MotivationCardView(
                    sectionTitle: HomeDailyWisdom.sectionTitle(for: app.mode),
                    text: vm.currentQuote(for: app.mode)
                ) {
                    vm.refreshQuote(mode: app.mode)
                }
            }
            .padding(.vertical)
        }
        .navigationTitle(app.modeConfig.title)
        .onAppear {
            vm.ensureValidIndex(for: app.mode)
            app.syncStreakDaysFromCheckins(context: modelContext)
            MagazineCozeWebWarmup.prefetch(for: app.mode)
            MagazineCozeWebWarmup.prefetchOtherModes(excluding: app.mode)
        }
        .onChange(of: app.mode) { _, newMode in
            vm.pickRandomQuote(for: newMode)
            app.syncStreakDaysFromCheckins(context: modelContext)
            MagazineCozeWebWarmup.prefetch(for: newMode)
            MagazineCozeWebWarmup.prefetchOtherModes(excluding: newMode)
        }
        .alert("确认\(app.modeConfig.relapseText)？", isPresented: $showRelapseConfirm) {
            Button("取消", role: .cancel) {}
            Button("确认破戒", role: .destructive) {
                app.handleFailure(context: modelContext)
            }
        } message: {
            Text("本次操作会清零连续天数，并扣除金币。请确认是否继续。")
        }
        .fullScreenCover(isPresented: $showModeYuanAssistant) {
            ModeYuanAssistantBrowserView(
                url: app.modeConfig.yuanAssistantURL,
                magazineNavigationTitle: app.mode.magazineScreenTitle
            )
                .id(app.mode)
        }
    }

    private var streakText: String {
        currentStreakDays == 0 ? "今天刚重置，从零开始！" : "当前已坚持 \(currentStreakDays) 天"
    }

    private var positiveCheckinSubtitle: String {
        if app.hasPositiveCheckinToday(context: modelContext) {
            return "今日已签到 · 本模式"
        }
        if app.isPositiveCheckinBlockedForToday() {
            return "今日已破戒，明日再签"
        }
        return "每日签到 · 本模式当天一次"
    }

    /// 仅当前模式下的打卡，用于连续天数（与其它模式隔离）
    private var modeCheckins: [CheckinRecord] {
        checkins.filter { $0.belongsTo(mode: app.mode) }
    }

    private var currentStreakDays: Int {
        CheckinStreakCalculator.consecutivePositiveStreak(records: modeCheckins)
    }
}

private struct ActionButtonLabel: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let background: LinearGradient

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: systemImage)
                .font(.title2)
            Text(title)
                .font(.headline.bold())
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.85))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .padding()
        .background(background)
        .cornerRadius(20)
    }
}

private struct QuickStatsView: View {
    let accentColor: Color
    let days: Int
    let level: Int
    let taskCount: Int
    let coin: Int
    let protectionCards: Int

    var body: some View {
        HStack(spacing: 12) {
            statCard(value: "\(days)", title: "连续天数", color: accentColor)
            statCard(value: "Lv.\(level)", title: "当前等级", color: .purple)
            statCard(value: "\(coin)", title: "金币", color: .yellow)
            statCard(value: "\(protectionCards)", title: "保护卡", color: .blue)
        }
        .padding(.horizontal)
    }

    private func statCard(value: String, title: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.title3.bold())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(color.opacity(0.12))
        .cornerRadius(16)
    }
}
