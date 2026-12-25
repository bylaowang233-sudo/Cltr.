import Combine
import SwiftUI

// MARK: - JJTI 戒酒体质指数（仅戒酒模式；结构与 JYTI / JSTI 对齐）

struct JJTIQuizView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modeAccentColor) private var modeAccentColor
    @StateObject private var vm = JJTIQuizViewModel()
    @State private var showGallery = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                if vm.isFinished, let result = vm.result {
                    JJTIResultView(result: result, retryAction: { vm.reset() }, showGalleryAction: { showGallery = true })
                } else {
                    JJTIQuestionView(
                        questionIndex: vm.currentIndex,
                        totalCount: vm.questions.count,
                        question: vm.currentQuestion,
                        selectedIndex: vm.selectedAnswer,
                        selectAction: { vm.select($0) }
                    )

                    Spacer(minLength: 0)

                    HStack(spacing: 12) {
                        Button("上一题") { vm.previous() }
                            .buttonStyle(.bordered)
                            .disabled(vm.currentIndex == 0)

                        Button(vm.isLastQuestion ? "查看结果" : "下一题") {
                            vm.nextOrFinish()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(modeAccentColor)
                        .disabled(vm.selectedAnswer == nil)
                    }
                }
            }
            .padding()
            .navigationTitle("JJTI 戒酒体质")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(isPresented: $showGallery) {
                JJTIGalleryView(highlightTitle: vm.result?.title)
            }
        }
    }
}

private final class JJTIQuizViewModel: ObservableObject {
    @Published var currentIndex = 0
    @Published var answers: [Int?] = Array(repeating: nil, count: JJTIQuizData.questions.count)
    @Published var result: JJTIResult?

    let questions = JJTIQuizData.questions

    init() {
        if let score = PersonalityAlmanacStore.shared.lastScore(for: .jjti) {
            let lo = questions.count
            let hi = questions.count * 4
            if (lo...hi).contains(score) {
                result = JJTIQuizData.result(forTotalScore: score)
            } else {
                PersonalityAlmanacStore.shared.clearLastScore(for: .jjti)
            }
        }
    }

    var currentQuestion: JJTIQuestion { questions[currentIndex] }
    var selectedAnswer: Int? { answers[currentIndex] }
    var isLastQuestion: Bool { currentIndex == questions.count - 1 }
    var isFinished: Bool { result != nil }

    func select(_ index: Int) { answers[currentIndex] = index }

    func previous() {
        guard currentIndex > 0 else { return }
        currentIndex -= 1
    }

    func nextOrFinish() {
        if isLastQuestion {
            finish()
        } else {
            currentIndex += 1
        }
    }

    func finish() {
        let total = answers.enumerated().reduce(into: 0) { sum, pair in
            guard let answer = pair.element else { return }
            sum += questions[pair.offset].options[answer].score
        }
        let r = JJTIQuizData.result(forTotalScore: total)
        result = r
        PersonalityAlmanacStore.shared.recordUnlocked(title: r.title, kind: .jjti)
        PersonalityAlmanacStore.shared.saveLastScore(total, kind: .jjti)
    }

    func reset() {
        PersonalityAlmanacStore.shared.clearLastScore(for: .jjti)
        currentIndex = 0
        answers = Array(repeating: nil, count: questions.count)
        result = nil
    }
}

private struct JJTIQuestionView: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let questionIndex: Int
    let totalCount: Int
    let question: JJTIQuestion
    let selectedIndex: Int?
    let selectAction: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("第 \(questionIndex + 1) / \(totalCount) 题")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int(Double(questionIndex + 1) / Double(totalCount) * 100))%")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: Double(questionIndex + 1), total: Double(totalCount))
                .tint(modeAccentColor)

            Text(question.text)
                .font(.title3.bold())
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 10) {
                ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                    Button {
                        selectAction(index)
                    } label: {
                        HStack(spacing: 12) {
                            Text(option.icon)
                                .font(.title3)
                                .frame(width: 34, height: 34)
                                .background(Color.primary.opacity(0.06))
                                .clipShape(RoundedRectangle(cornerRadius: 10))

                            Text(option.text)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)

                            Spacer()

                            Image(systemName: selectedIndex == index ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selectedIndex == index ? modeAccentColor : .secondary)
                        }
                        .padding()
                        .background(selectedIndex == index ? modeAccentColor.opacity(0.12) : Color(uiColor: .secondarySystemBackground))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(selectedIndex == index ? modeAccentColor.opacity(0.55) : Color.primary.opacity(0.06), lineWidth: 1)
                        )
                        .cornerRadius(16)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding()
        .background(Color(uiColor: .systemBackground))
        .cornerRadius(20)
    }
}

private struct JJTIResultView: View {
    let result: JJTIResult
    let retryAction: () -> Void
    let showGalleryAction: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 12) {
                    Image(result.imageName)
                        .resizable()
                        .renderingMode(.original)
                        .scaledToFit()
                        .frame(maxHeight: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .shadow(radius: 12)

                    Text(result.title)
                        .font(.title.bold())
                    Text(result.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 8) {
                        ForEach(result.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(result.tint.opacity(0.12))
                                .foregroundStyle(result.tint)
                                .cornerRadius(999)
                        }
                    }
                }
                .padding()
                .background(Color(uiColor: .secondarySystemBackground))
                .cornerRadius(24)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("体质报告")
                            .font(.headline.bold())
                        Spacer()
                        Text(result.scoreSummary)
                            .font(.caption.bold())
                            .foregroundStyle(result.tint)
                    }

                    Text(result.detail)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .lineSpacing(4)

                    Divider()

                    Text("建议")
                        .font(.subheadline.bold())
                    Text(result.recommendation)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)
                }
                .padding()
                .background(Color(uiColor: .secondarySystemBackground))
                .cornerRadius(20)

                HStack(spacing: 12) {
                    Button("查看图鉴") {
                        showGalleryAction()
                    }
                    .buttonStyle(.bordered)

                    Button("重新测试") {
                        retryAction()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(.vertical)
        }
    }
}

struct JJTIGalleryView: View {
    @Environment(\.dismiss) private var dismiss

    var highlightTitle: String?

    private let items = JJTIQuizData.galleryItems

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    ForEach(items, id: \.title) { item in
                        NavigationLink(value: item.title) {
                            galleryCell(item: item, isHighlight: item.title == highlightTitle)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle("JJTI 体质图鉴")
            .navigationDestination(for: String.self) { title in
                if let profile = JJTIQuizData.profile(forTitle: title) {
                    JJTIProfileDetailView(result: profile)
                } else {
                    Text("未找到该体质")
                        .foregroundStyle(.secondary)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    @ViewBuilder
    private func galleryCell(item: JJTIResult, isHighlight: Bool) -> some View {
        let unlocked = PersonalityAlmanacStore.shared.unlockedTitles(for: .jjti).contains(item.title)
        VStack(spacing: 10) {
            ZStack(alignment: .topTrailing) {
                Image(item.imageName)
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(height: 120)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                if unlocked {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.caption)
                        .foregroundStyle(.green)
                        .padding(6)
                        .background(.ultraThinMaterial, in: Circle())
                        .padding(4)
                }
            }

            Text(item.title)
                .font(.headline.bold())
                .foregroundStyle(.primary)
            Text(item.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(uiColor: .secondarySystemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(isHighlight ? Color.accentColor.opacity(0.65) : Color.clear, lineWidth: 2)
        )
        .cornerRadius(18)
    }
}

private struct JJTIProfileDetailView: View {
    let result: JJTIResult

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(result.imageName)
                    .resizable()
                    .renderingMode(.original)
                    .scaledToFit()
                    .frame(maxHeight: 280)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
                    .shadow(radius: 12)

                VStack(spacing: 8) {
                    Text(result.title)
                        .font(.title.bold())
                    Text(result.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 8) {
                        ForEach(result.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(result.tint.opacity(0.12))
                                .foregroundStyle(result.tint)
                                .cornerRadius(999)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("体质介绍")
                            .font(.headline.bold())
                        Spacer()
                        Text(result.scoreSummary)
                            .font(.caption.bold())
                            .foregroundStyle(result.tint)
                    }
                    Text(result.detail)
                        .font(.body)
                        .foregroundStyle(.primary)
                        .lineSpacing(4)

                    Divider()

                    Text("建议")
                        .font(.subheadline.bold())
                    Text(result.recommendation)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemBackground))
                .cornerRadius(20)
            }
            .padding()
        }
        .navigationTitle(result.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct JJTIQuestion {
    let text: String
    let options: [JJTIOption]
}

private struct JJTIOption {
    let icon: String
    let text: String
    let score: Int
}

private struct JJTIResult {
    let title: String
    let subtitle: String
    let detail: String
    let tags: [String]
    let tint: Color
    let imageName: String
    let scoreSummary: String
    let recommendation: String
}

private enum JJTIQuizData {
    static let questions: [JJTIQuestion] = [
        .init(text: "你的饮酒频率是？", options: abcd("几乎不喝 / 节假日偶尔喝", "每周 1–2 次", "每周 3–4 次", "几乎每天都喝")),
        .init(text: "你的单次饮酒量变化？", options: abcd("多年酒量稳定，浅尝辄止", "偶尔多喝，日常适量", "酒量慢慢变大，越喝越多", "必须喝到微醺、喝醉才满足")),
        .init(text: "是否有空腹喝酒、早起喝酒的习惯？", options: abcd("从不", "极少特殊情况", "偶尔会", "经常习惯性空腹、晨起饮酒")),
        .init(text: "会不会独自偷偷喝酒、刻意隐瞒他人？", options: abcd("完全不会", "只在聚会场合喝酒", "心情不好会独自小酌", "经常独自酗酒，刻意隐瞒")),
        .init(text: "压力大、情绪差时，是否靠喝酒缓解？", options: abcd("运动、听歌等其他方式调节", "很少借酒消愁", "习惯性喝酒缓解情绪", "不喝酒就无法平复心情")),
        .init(text: "日常生活是否无酒不欢？", options: abcd("喝酒非必需品", "仅应酬饭局喝酒", "在家吃饭常会配酒", "三餐、每晚必喝，离不开酒")),
        .init(text: "身体对酒精的耐受度变化？", options: abcd("少量就有醉意，自控力强", "酒量无明显变化", "需要喝更多才有感觉", "大量饮酒也不易醉")),
        .init(text: "每周累计饮酒时长？", options: abcd("1 小时以内", "1–3 小时", "3–6 小时", "6 小时以上")),
        .init(text: "长期饮酒后是否有身体不适？", options: abcd("无任何不适", "偶尔宿醉头晕", "经常胃痛、乏力、肝区不适", "长期身体不适，问题严重")),
        .init(text: "停止喝酒后有无戒断反应？", options: abcd("完全没有", "只是轻微不习惯", "烦躁、心慌、失眠", "手抖、焦虑、坐立难安")),
        .init(text: "是否依赖酒精才能睡觉？", options: abcd("不影响睡眠", "偶尔酒后睡不好", "需要喝酒才能入睡", "不喝酒就严重失眠")),
        .init(text: "长期喝酒后记忆力变化？", options: abcd("无变化", "偶尔酒后健忘", "经常断片、记性变差", "认知下降、注意力涣散")),
        .init(text: "酒后情绪控制情况？", options: abcd("情绪稳定，举止得体", "偶尔情绪波动", "容易暴躁、冲动、emo", "经常酒后失控、吵架失态")),
        .init(text: "宿醉是否影响次日生活？", options: abcd("毫无影响", "轻微疲惫，快速恢复", "精神萎靡，耽误小事", "频繁耽误工作与出行"))
    ]

    private static func abcd(_ a: String, _ b: String, _ c: String, _ d: String) -> [JJTIOption] {
        [
            .init(icon: "A", text: a, score: 1),
            .init(icon: "B", text: b, score: 2),
            .init(icon: "C", text: c, score: 3),
            .init(icon: "D", text: d, score: 4)
        ]
    }

    /// 14 题，每题 1–4 分，总分 14–56；分数越高依赖与风险越高，映射到 12 种体质。
    static func result(forTotalScore total: Int) -> JJTIResult {
        let minScore = questions.count
        let maxScore = questions.count * 4
        let clamped = min(maxScore, max(minScore, total))
        let span = max(maxScore - minScore, 1)
        var idx = (clamped - minScore) * profiles.count / span
        if idx >= profiles.count { idx = profiles.count - 1 }
        return profiles[idx]
    }

    static func profile(forTitle title: String) -> JJTIResult? {
        profiles.first { $0.title == title }
    }

    static var galleryItems: [JJTIResult] { profiles }

    private static let profiles: [JJTIResult] = [
        .init(
            title: "酒精隔绝体",
            subtitle: "OIL",
            detail: "油和酒精无法混合就像你无法接受酒精一样，也相当于数学题 A=C，B=C，那么……",
            tags: ["不沾酒", "低依赖"],
            tint: .yellow,
            imageName: "jjti_OIL",
            scoreSummary: "饮酒极少或拒绝",
            recommendation: "继续保持清晰边界；社交场合可提前说明不喝酒，备好无酒精饮品。"
        ),
        .init(
            title: "过敏者",
            subtitle: "AFRAID",
            detail: "不管你是过敏还是对酒的味道与气味无法接受，你的身体仿佛安装了酒精隔绝器无法接受任何一滴酒精穿越你的身体。",
            tags: ["生理排斥", "敏感"],
            tint: .orange,
            imageName: "jjti_AFRAID",
            scoreSummary: "身体或心理强烈排斥",
            recommendation: "不必勉强应酬；就医确认是否酒精过敏，并告知亲友你的底线。"
        ),
        .init(
            title: "小酌者",
            subtitle: "LIGHT",
            detail: "小酌怡情，大酌伤身，不管你是刚开始喝酒还是喝了很多年了，享受小酌带来愉悦的你无时无刻都有适度饮酒的意识。",
            tags: ["适度", "自控"],
            tint: .mint,
            imageName: "jjti_SIP",
            scoreSummary: "有节制地饮用",
            recommendation: "坚持「上限 + 间隔」原则；重要日子也守住底线，避免情境升级。"
        ),
        .init(
            title: "丹麦老师",
            subtitle: "MAI",
            detail: "根据芬恩·斯卡德鲁斯的理论，摄入适度酒精可以让人变得更自信并充满活力；某位丹麦老师通过这样的理论来为身体摄入不同量的酒精浓度来提高工作效率，让自己的生活发生了改变，而你总结了他的经历：合理饮酒，远离酒精造成的危害。",
            tags: ["理性", "节律"],
            tint: .blue,
            imageName: "jjti_MAI",
            scoreSummary: "偏理性与结构化",
            recommendation: "用记录与计划替代「凭感觉喝」；若发现依赖上升，及时调整策略。"
        ),
        .init(
            title: "乙醇教父",
            subtitle: "FATHER",
            detail: "百杯不醉，千杯不倒，小趴菜杀手，深不可测的酒量让你成为每次酒局最严厉的父亲。",
            tags: ["高耐受", "社交中心"],
            tint: .purple,
            imageName: "jjti_FATHER",
            scoreSummary: "酒量与场合压力偏高",
            recommendation: "高耐受不等于无伤害；定期体检，主动设置「无酒周」让身体恢复。"
        ),
        .init(
            title: "酒蒙子",
            subtitle: "DRUNKER",
            detail: "对酒精忠实的人群，几天不喝酒就浑身难受，地上的空瓶子是他们最耀眼的战绩。",
            tags: ["高频", "渴求"],
            tint: .pink,
            imageName: "jjti_DRUNKER",
            scoreSummary: "依赖感增强",
            recommendation: "从减量与拉长间隔开始；寻求专业戒酒支持，别独自硬扛戒断。"
        ),
        .init(
            title: "永不投降",
            subtitle: "QIU",
            detail: "你与一位二战巨人类似，不是说你有他的当机立断与坚持不懈，而是你有他长期酗酒的特质；当你自己喝酒快断片的时候，喊出继续喝的话语，与这位伟人当年在议会上发表对德国永不投降的口气形成了异曲同工之妙。",
            tags: ["硬撑", "否认风险"],
            tint: .brown,
            imageName: "jjti_QIU",
            scoreSummary: "强撑型饮酒",
            recommendation: "把「面子」换成「健康指标」；设硬停止线并找人监督执行。"
        ),
        .init(
            title: "古拉加斯",
            subtitle: "TONG",
            detail: "「来一杯吧」，吓哭了，啤酒肚都可以用来撞人了。",
            tags: ["过量", "躯体信号"],
            tint: .red.opacity(0.85),
            imageName: "jjti_TONG",
            scoreSummary: "长期过量明显",
            recommendation: "重视体重、血压与肝功能；逐步减杯数，用低度或无酒精替代社交手持物。"
        ),
        .init(
            title: "将军",
            subtitle: "JIN",
            detail: "差点成为东方最耀眼的太阳，你脸上的红光仿佛可以照亮任何一处阴暗的角落。",
            tags: ["潮红", "警示"],
            tint: .red,
            imageName: "jjti_JIN",
            scoreSummary: "身体反应突出",
            recommendation: "脸红并非「能喝」；出现不适立即停酒并咨询医生。"
        ),
        .init(
            title: "大哥",
            subtitle: "CA",
            detail: "今天是文喝还是武喝，文喝消失 3 周，武喝消失 3 月。",
            tags: ["酒桌文化", "极端量"],
            tint: .red,
            imageName: "jjti_CA",
            scoreSummary: "场合性爆发饮酒",
            recommendation: "提前声明上限；能推则推，用离场策略替代拼酒。"
        ),
        .init(
            title: "陀螺",
            subtitle: "TES",
            detail: "每天的世界天旋地转，像一个陀螺一样被酒精猛抽旋转；简而言之，身为最高智商动物的你成为了酒精的玩具。",
            tags: ["失控感", "戒断"],
            tint: .indigo,
            imageName: "jjti_TES",
            scoreSummary: "身心节律紊乱",
            recommendation: "优先稳定睡眠与情绪；医疗评估戒断风险，避免突然停酒引发危险。"
        ),
        .init(
            title: "酒瓶",
            subtitle: "BOTTLE",
            detail: "将自己的身份从饮酒者变成容器需要很大的努力，但是你做到了。",
            tags: ["极高风险", "紧迫"],
            tint: .red.opacity(0.95),
            imageName: "jjti_BOTTLE",
            scoreSummary: "极高依赖与损害",
            recommendation: "强烈建议尽快就医或戒酒门诊；告知家人，制定可执行的递减与应急方案。"
        )
    ]
}
