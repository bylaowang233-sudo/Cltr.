import SwiftUI
import SwiftData
import Combine

struct BattlePlanFlowView: View {
    @EnvironmentObject private var app: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modeAccentColor) private var modeAccentColor
    @Query(sort: \CheckinRecord.date, order: .reverse) private var checkins: [CheckinRecord]
    @StateObject private var vm = BattlePlanQuizViewModel()
    @State private var isQuizzing = false

    private var questions: [QuizQuestion] { BattlePlanQuizData.questions(for: app.mode) }

    /// 与首页圆环一致：按当前模式 + SwiftData 正向打卡链计算连续天数
    private var planStreakDays: Int {
        let modeRecords = checkins.filter { $0.belongsTo(mode: app.mode) }
        return CheckinStreakCalculator.consecutivePositiveStreak(records: modeRecords)
    }

    private var safeQuestionIndex: Int {
        guard !questions.isEmpty else { return 0 }
        return min(vm.currentIndex, questions.count - 1)
    }

    private var currentQuizQuestion: QuizQuestion {
        questions[safeQuestionIndex]
    }

    private var sheetKind: BattlePlanSheetKind {
        if app.battlePlanActive && app.battlePlanTargetDays > 0 { return .active }
        if app.battleAssessmentScore > 0 && !app.battlePlanActive { return .decide }
        return .intro
    }

    var body: some View {
        NavigationStack {
            Group {
                if isQuizzing {
                    quizContent
                } else {
                    switch sheetKind {
                    case .intro:
                        introContent
                    case .decide:
                        decideContent
                    case .active:
                        activeContent
                    }
                }
            }
            .padding()
            .navigationTitle("作战计划")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .onAppear {
            vm.prepare(questionCount: questions.count)
        }
        .onChange(of: app.mode) { _, _ in
            vm.prepare(questionCount: questions.count)
            isQuizzing = false
        }
    }

    private var introContent: some View {
        VStack(spacing: 18) {
            Image(systemName: "scope")
                .font(.system(size: 48))
                .foregroundStyle(modeAccentColor)
            Text("先测上瘾程度，再定作战天数")
                .font(AppKaiFont.font(size: 24, weight: .semibold))
                .foregroundStyle(app.modeKaiBodyTextColor)
                .multilineTextAlignment(.center)
            Text("共 10 题，内容与当前模式「\(app.modeConfig.title)」匹配；数据与其它模式隔离。")
                .font(AppKaiFont.font(size: 15))
                .foregroundStyle(app.modeKaiMutedTextColor)
                .multilineTextAlignment(.center)
            Button("开始测评") {
                vm.prepare(questionCount: questions.count)
                isQuizzing = true
            }
            .buttonStyle(.borderedProminent)
            .tint(modeAccentColor)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var quizContent: some View {
        Group {
            if questions.isEmpty {
                Text("当前模式题库为空，请稍后再试。")
                    .font(AppKaiFont.font(size: 17))
                    .foregroundStyle(app.modeKaiMutedTextColor)
            } else {
                quizForm
            }
        }
    }

    private var quizForm: some View {
        VStack(spacing: 16) {
            HStack {
                Text("第 \(safeQuestionIndex + 1) / \(questions.count) 题")
                    .font(AppKaiFont.font(size: 13, weight: .semibold))
                    .foregroundStyle(app.modeKaiMutedTextColor)
                Spacer()
                Text(questions.isEmpty ? "0%" : "\(Int(Double(safeQuestionIndex + 1) / Double(questions.count) * 100))%")
                    .font(AppKaiFont.font(size: 13, weight: .semibold))
                    .foregroundStyle(app.modeKaiMutedTextColor)
            }
            ProgressView(value: Double(safeQuestionIndex + 1), total: Double(max(questions.count, 1)))
                .tint(modeAccentColor)

            Text(currentQuizQuestion.question)
                .font(AppKaiFont.font(size: 20, weight: .semibold))
                .foregroundStyle(app.modeKaiBodyTextColor)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(Array(currentQuizQuestion.options.enumerated()), id: \.offset) { index, option in
                        Button {
                            vm.select(index)
                        } label: {
                            HStack(spacing: 12) {
                                Text(option.icon)
                                    .font(AppKaiFont.font(size: 18))
                                    .foregroundStyle(app.modeKaiBodyTextColor)
                                    .frame(width: 32, height: 32)
                                    .background(Color.primary.opacity(0.06))
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                Text(option.text)
                                    .font(AppKaiFont.font(size: 16))
                                    .foregroundStyle(app.modeKaiBodyTextColor)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                Image(systemName: vm.selectedIndex == index ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(vm.selectedIndex == index ? modeAccentColor : .secondary)
                            }
                            .padding()
                            .background(vm.selectedIndex == index ? modeAccentColor.opacity(0.12) : Color(uiColor: .secondarySystemBackground))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(vm.selectedIndex == index ? modeAccentColor.opacity(0.5) : Color.primary.opacity(0.06), lineWidth: 1)
                            )
                            .cornerRadius(14)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack(spacing: 12) {
                Button("上一题") { vm.previous() }
                    .buttonStyle(.bordered)
                    .disabled(vm.currentIndex == 0)
                Button(vm.currentIndex == max(questions.count - 1, 0) ? "完成测评" : "下一题") {
                    if questions.isEmpty { return }
                    if vm.currentIndex == questions.count - 1 {
                        let total = vm.totalScore(questions: questions)
                        app.applyBattleAssessment(totalScore: total)
                        isQuizzing = false
                    } else {
                        vm.next()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(modeAccentColor)
                .disabled(vm.selectedIndex == nil)
            }
        }
    }

    private var decideContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(app.battlePlanBadge)
                    .font(AppKaiFont.font(size: 20, weight: .semibold))
                    .foregroundStyle(modeAccentColor)
                Text(app.battlePlanSummary)
                    .font(AppKaiFont.font(size: 17))
                    .foregroundStyle(app.modeKaiBodyTextColor)
                    .lineSpacing(6)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("作战目标")
                        .font(AppKaiFont.font(size: 16, weight: .semibold))
                        .foregroundStyle(app.modeKaiBodyTextColor)
                    Text("\(app.battlePlanTargetDays) 天")
                        .font(AppKaiFont.font(size: 26, weight: .bold))
                        .foregroundStyle(modeAccentColor)
                }
                .padding(.top, 4)

                Text("选「继续」则按此天数执行作战进度；选「放弃」则本次测评作废，可重新测评。")
                    .font(AppKaiFont.font(size: 14))
                    .foregroundStyle(app.modeKaiMutedTextColor)

                HStack(spacing: 12) {
                    Button("放弃", role: .destructive) {
                        app.clearBattleAssessment()
                    }
                    .buttonStyle(.bordered)
                    Button("继续") {
                        app.activateBattlePlan()
                        app.showToast("作战计划已激活，主页圆环目标已同步")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(modeAccentColor)
                }
                .padding(.top, 8)
            }
        }
    }

    private var activeContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(app.battlePlanBadge)
                    .font(AppKaiFont.font(size: 20, weight: .semibold))
                    .foregroundStyle(modeAccentColor)
                Text(app.battlePlanSummary)
                    .font(AppKaiFont.font(size: 16))
                    .foregroundStyle(app.modeKaiMutedTextColor)
                    .lineSpacing(5)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("作战进度")
                            .font(AppKaiFont.font(size: 16, weight: .semibold))
                            .foregroundStyle(app.modeKaiBodyTextColor)
                        Spacer()
                        Text("\(min(planStreakDays, app.battlePlanTargetDays)) / \(app.battlePlanTargetDays) 天")
                            .font(AppKaiFont.font(size: 14, weight: .semibold))
                            .foregroundStyle(modeAccentColor)
                    }
                    ProgressView(
                        value: Double(min(planStreakDays, app.battlePlanTargetDays)),
                        total: Double(max(app.battlePlanTargetDays, 1))
                    )
                    .tint(modeAccentColor)
                }
                .padding()
                .background(.thinMaterial)
                .cornerRadius(16)

                Text("进度与首页圆环一致，按当前模式在日历里的「连续正向打卡」计算；破戒或负向打卡打断后条会回退。")
                    .font(AppKaiFont.font(size: 13))
                    .foregroundStyle(app.modeKaiMutedTextColor)

                Button("重新制定作战计划") {
                    app.clearBattleAssessment()
                    app.showToast("已清空，可重新测评")
                }
                .font(.subheadline.bold())
                .padding(.top, 8)
            }
        }
    }
}

private enum BattlePlanSheetKind {
    case intro, decide, active
}

@MainActor
private final class BattlePlanQuizViewModel: ObservableObject {
    @Published var currentIndex = 0
    @Published var answers: [Int?] = []

    var selectedIndex: Int? {
        guard answers.indices.contains(currentIndex) else { return nil }
        return answers[currentIndex]
    }

    func prepare(questionCount: Int) {
        currentIndex = 0
        answers = Array(repeating: nil, count: questionCount)
    }

    func select(_ index: Int) {
        guard answers.indices.contains(currentIndex) else { return }
        answers[currentIndex] = index
    }

    func previous() {
        guard currentIndex > 0 else { return }
        currentIndex -= 1
    }

    func next() {
        guard currentIndex < answers.count - 1 else { return }
        currentIndex += 1
    }

    func totalScore(questions: [QuizQuestion]) -> Int {
        answers.enumerated().reduce(0) { sum, pair in
            guard let idx = pair.element, questions[pair.offset].options.indices.contains(idx) else { return sum }
            return sum + questions[pair.offset].options[idx].score
        }
    }
}
