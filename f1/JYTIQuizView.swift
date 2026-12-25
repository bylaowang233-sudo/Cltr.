import Combine
import SwiftUI

// MARK: - JYTI 戒烟体质指数（仅戒烟模式；结构与 JSTI 对齐）

struct JYTIQuizView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modeAccentColor) private var modeAccentColor
    @StateObject private var vm = JYTIQuizViewModel()
    @State private var showGallery = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                if vm.isFinished, let result = vm.result {
                    JYTIResultView(result: result, retryAction: { vm.reset() }, showGalleryAction: { showGallery = true })
                } else {
                    JYTIQuestionView(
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
            .navigationTitle("JYTI 戒烟体质")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(isPresented: $showGallery) {
                JYTIGalleryView(highlightTitle: vm.result?.title)
            }
        }
    }
}

private final class JYTIQuizViewModel: ObservableObject {
    @Published var currentIndex = 0
    @Published var answers: [Int?] = Array(repeating: nil, count: JYTIQuizData.questions.count)
    @Published var result: JYTIResult?

    let questions = JYTIQuizData.questions

    init() {
        if let score = PersonalityAlmanacStore.shared.lastScore(for: .jyti) {
            let lo = questions.count
            let hi = questions.count * 4
            if (lo...hi).contains(score) {
                result = JYTIQuizData.result(forTotalScore: score)
            } else {
                PersonalityAlmanacStore.shared.clearLastScore(for: .jyti)
            }
        }
    }

    var currentQuestion: JYTIQuestion { questions[currentIndex] }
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
        let r = JYTIQuizData.result(forTotalScore: total)
        result = r
        PersonalityAlmanacStore.shared.recordUnlocked(title: r.title, kind: .jyti)
        PersonalityAlmanacStore.shared.saveLastScore(total, kind: .jyti)
    }

    func reset() {
        PersonalityAlmanacStore.shared.clearLastScore(for: .jyti)
        currentIndex = 0
        answers = Array(repeating: nil, count: questions.count)
        result = nil
    }
}

private struct JYTIQuestionView: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let questionIndex: Int
    let totalCount: Int
    let question: JYTIQuestion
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

private struct JYTIResultView: View {
    let result: JYTIResult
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

struct JYTIGalleryView: View {
    @Environment(\.dismiss) private var dismiss

    /// 从结果页进入时可高亮本次人格；从工具页进入传 `nil`。
    var highlightTitle: String?

    private let items = JYTIQuizData.galleryItems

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
            .navigationTitle("JYTI 体质图鉴")
            .navigationDestination(for: String.self) { title in
                if let profile = JYTIQuizData.profile(forTitle: title) {
                    JYTIProfileDetailView(result: profile)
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
    private func galleryCell(item: JYTIResult, isHighlight: Bool) -> some View {
        let unlocked = PersonalityAlmanacStore.shared.unlockedTitles(for: .jyti).contains(item.title)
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

private struct JYTIProfileDetailView: View {
    let result: JYTIResult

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

private struct JYTIQuestion {
    let text: String
    let options: [JYTIOption]
}

private struct JYTIOption {
    let icon: String
    let text: String
    let score: Int
}

private struct JYTIResult {
    let title: String
    let subtitle: String
    let detail: String
    let tags: [String]
    let tint: Color
    let imageName: String
    let scoreSummary: String
    let recommendation: String
}

private enum JYTIQuizData {
    static let questions: [JYTIQuestion] = [
        .init(text: "日常日均吸烟量？", options: abcd("几乎不抽", "1–5 支", "6–15 支", "15 支以上")),
        .init(text: "压力大、熬夜、聚餐时吸烟量？", options: abcd("完全不变", "少量增加", "明显增多", "翻倍猛抽")),
        .init(text: "是否会无意识超量抽烟，超出自我控制？", options: abcd("从不", "偶尔", "经常", "每次都这样")),
        .init(text: "近一年吸烟量变化？", options: abcd("持续减少", "基本持平", "缓慢增加", "大幅变多")),
        .init(text: "早上起床第一件事是否想抽烟？", options: abcd("完全不想", "偶尔念想", "很想抽", "立刻就要抽")),
        .init(text: "长时间不抽烟，多久出现烦躁、心慌等戒断反应？", options: abcd("一整天无不适", "4 小时以上", "1–3 小时", "半小时内")),
        .init(text: "在禁烟场所，仍会忍不住想偷偷抽烟？", options: abcd("自觉遵守", "稍有念想", "忍不住克制", "总想违规偷抽")),
        .init(text: "是否清楚吸烟对心肺、血管的具体健康危害？", options: abcd("非常清楚并重视", "大致了解", "知道但不在意", "完全不了解")),
        .init(text: "是否觉得抽烟解压、舒缓情绪，无法替代？", options: abcd("完全不会", "轻微作用", "很依赖", "离开烟无法调节情绪")),
        .init(text: "能否客观承认自己存在烟瘾、依赖香烟？", options: abcd("完全承认并正视", "勉强认可", "不愿承认", "坚决否认")),
        .init(text: "你是否有过减烟或戒烟的想法？", options: abcd("长期坚定想戒烟", "偶尔有想法", "很少考虑", "从无想法")),
        .init(text: "能否为了自身与家人健康主动控制吸烟？", options: abcd("愿意严格管控", "可以适当克制", "不太愿意约束", "拒绝任何限制"))
    ]

    private static func abcd(_ a: String, _ b: String, _ c: String, _ d: String) -> [JYTIOption] {
        [
            .init(icon: "A", text: a, score: 1),
            .init(icon: "B", text: b, score: 2),
            .init(icon: "C", text: c, score: 3),
            .init(icon: "D", text: d, score: 4)
        ]
    }

    /// 12 题，每题 1–4 分，总分 12–48；分数越高依赖与风险越高，映射到 15 种体质。
    static func result(forTotalScore total: Int) -> JYTIResult {
        let minScore = questions.count
        let maxScore = questions.count * 4
        let clamped = min(maxScore, max(minScore, total))
        let span = max(maxScore - minScore, 1)
        var idx = (clamped - minScore) * 15 / span
        if idx >= 15 { idx = 14 }
        return profiles[idx]
    }

    static func profile(forTitle title: String) -> JYTIResult? {
        profiles.first { $0.title == title }
    }

    static var galleryItems: [JYTIResult] { profiles }

    private static let profiles: [JYTIResult] = [
        .init(
            title: "肺净者",
            subtitle: "CLEAN",
            detail: "不沾烟草，自有清风相伴。不染烟气，自有花香缠身。",
            tags: ["无烟", "清爽", "低风险"],
            tint: .mint,
            imageName: "jyti_CLEAN",
            scoreSummary: "依赖偏低",
            recommendation: "保持无烟环境，远离诱导场合；可帮助身边吸烟者了解二手烟危害。"
        ),
        .init(
            title: "二手烟吸入者",
            subtitle: "FXXK-U",
            detail: "看见你的我想起了当年天天被我烟味熏陶的同桌，讨厌烟味的你似乎有一种特殊能力，无论是在什么地方烟味的出现仿佛都是符合天时地利人和的事。",
            tags: ["被动吸烟", "环境"],
            tint: .cyan,
            imageName: "jyti_FXXK_U",
            scoreSummary: "环境暴露偏高",
            recommendation: "优先规避密闭烟环境，室内勤通风；可准备口罩或礼貌沟通远离吸烟区。"
        ),
        .init(
            title: "逼哥",
            subtitle: "JIA-HAO",
            detail: "好像每个人身边都会存在这样一种人，不会抽烟却又很想抽烟，并且喜欢在很多人面前展示自己抽烟，当所有人迟疑的目光看向他们时可能会给他们带来一种满足感，有些老烟鬼不要笑，因为你可能也有这样风光的经历。",
            tags: ["表演型", "偶发"],
            tint: .blue,
            imageName: "jyti_JIA_HAO",
            scoreSummary: "社交展示倾向",
            recommendation: "分清「想被看见」与真实需求；用运动、音乐等替代在人群中的「表演出口」。"
        ),
        .init(
            title: "焦虑者",
            subtitle: "AIYO",
            detail: "压力很大的时候来上一根，其他时间扔与清风作伴，可能是烟味的刺鼻与苦感恰好可以帮他们分担一些生活的苦。",
            tags: ["压力", "情境性"],
            tint: .orange,
            imageName: "jyti_AIYO",
            scoreSummary: "压力触发明显",
            recommendation: "建立非烟解压清单：快走、冷水洗脸、呼吸练习；压缩「压力—点烟」的自动链接。"
        ),
        .init(
            title: "黑夜者",
            subtitle: "EMO",
            detail: "「我不落泪，情绪零碎」，烟气任随晚风吹散，绿色的聊天框与尴尬的感叹号还有你调皮的泪珠在这样一个平凡的夜晚铸就了一段你人生里不可磨灭的记忆。",
            tags: ["夜间", "情绪"],
            tint: .purple,
            imageName: "jyti_EMO",
            scoreSummary: "夜间情绪波动",
            recommendation: "睡前 1 小时远离手机与烟；用固定仪式（洗漱、轻音乐）结束一天，降低孤独感驱动的吸烟。"
        ),
        .init(
            title: "强者",
            subtitle: "WIN",
            detail: "来上一根，在短时间内通过刺激大脑的方式来让自己的精力集中，让事情变的事半功倍，在这里没有倡导抽烟的意思，相反长时间抽烟会让人烦躁，走神，焦虑，所以不抽少抽才是正路。",
            tags: ["提神", "节律"],
            tint: .green,
            imageName: "jyti_WIN",
            scoreSummary: "功能性依赖初显",
            recommendation: "用咖啡因、短时小睡、番茄钟替代「靠烟提神」；逐步拉长无烟工作块。"
        ),
        .init(
            title: "POP--DRILL",
            subtitle: "DRILL",
            detail: "「DJ，drop that beat」「叮—嘶——呼——」",
            tags: ["社交节奏", "场合"],
            tint: .pink,
            imageName: "jyti_DRILL",
            scoreSummary: "场合性加重",
            recommendation: "聚会前设定上限（支数/时间）；选无酒精或无烟局，带口香糖替代手持习惯。"
        ),
        .init(
            title: "WANG--FURONG",
            subtitle: "FURONG",
            detail: "「成长的烦恼算什么」芙蓉王前调坚果烘焙香，中段蜂蜜甜润，尾调雪松木香；清香不杂、醇和不烈。烟气细腻绵软、入喉顺滑，浓度与劲头适中，不呛不辣。这种人有品而瘾大。",
            tags: ["口感依赖", "品味型"],
            tint: .brown,
            imageName: "jyti_FURONG",
            scoreSummary: "口感与仪式依赖",
            recommendation: "记录「第一口满足」是否可被茶、嗅香、咀嚼替代；尝试逐步降焦油/减量而非硬断。"
        ),
        .init(
            title: "两根",
            subtitle: "NIDA",
            detail: "我要抽烟，我要一次性抽两根，少抽点吧弟兄，再这样两根两根的抽，真怕你哪天检查出惊喜。",
            tags: ["过量", "警示"],
            tint: .red.opacity(0.85),
            imageName: "jyti_NIDA",
            scoreSummary: "单次剂量偏高",
            recommendation: "把「一次两根」改为「一次一根+延迟 10 分钟」；配合日历打卡看见递减曲线。"
        ),
        .init(
            title: "三根",
            subtitle: "3-FIRE",
            detail: "三根一起点燃，第一口，嗅觉被点燃了，第二口，严重的世界被点燃了，第三口，你的肺被点燃了。",
            tags: ["极端量", "高危"],
            tint: .red,
            imageName: "jyti_3FIRE",
            scoreSummary: "爆发式吸烟",
            recommendation: "立刻做体检与呼吸科咨询；短期用尼古丁替代疗法或医嘱方案，避免继续叠加剂量。"
        ),
        .init(
            title: "黑肺者",
            subtitle: "BLACK",
            detail: "如果说在英雄联盟里面，大师是普通人的天花板，那么你就是抽烟者里面的天花板，含烟量太高，都熏到眼睛了。",
            tags: ["高暴露", "长期"],
            tint: .gray,
            imageName: "jyti_BLACK",
            scoreSummary: "长期高负荷",
            recommendation: "优先医学评估（肺功能、影像）；制定递减表并移除家中烟具，寻求专业戒烟门诊。"
        ),
        .init(
            title: "DRUGGER--CAN'T STOP",
            subtitle: "CAN'T STOP",
            detail: "抽烟本来是一件合法的事，而香烟的成分也与毒品大相径庭，为什么别人看你抽烟的时候都觉得你在香烟里面加了某种物质，让你对香烟如此痴迷，你不停歇的方式是为了帮助国家多造几发炮弹吗？",
            tags: ["强依赖", "失控感"],
            tint: .red,
            imageName: "jyti_DRUGGER",
            scoreSummary: "依赖显著",
            recommendation: "承认依赖是第一步；结合行为治疗与药物辅助（遵医嘱），不要独自硬扛戒断高峰。"
        ),
        .init(
            title: "烟囱",
            subtitle: "SMOKE",
            detail: "看过烟囱吗，现在的大城市很难看到甚至没有，建议你去乡下的小村子里，边享受田园风光的同时边看看自己吐烟子的样子是什么样的。",
            tags: ["大量吞吐", "习惯"],
            tint: .orange.opacity(0.9),
            imageName: "jyti_SMOKE",
            scoreSummary: "持续大量吸烟",
            recommendation: "拍摄/记录每日支数提高觉察；把「抽烟时段」逐个推迟 15 分钟，打破自动化链条。"
        ),
        .init(
            title: "油烟机",
            subtitle: "HUHU",
            detail: "鹏之大不知其几千里也，而你的肺之强，不知能容下几千吨的烟气。",
            tags: ["耐受", "误区"],
            tint: .teal,
            imageName: "jyti_HUHU",
            scoreSummary: "耐受掩盖伤害",
            recommendation: "用客观指标（咳嗽、运动耐量）代替主观「还能吸」；逐步减量并监测血压心率变化。"
        ),
        .init(
            title: "烟子",
            subtitle: "CO2",
            detail: "冷知识，人无法生活在二氧化碳浓度高的空气中，热知识，你已经脱离了动物的范畴，仿佛你就是二氧化碳的一部分，在空气里自由自在的漂浮着。",
            tags: ["极高风险", "紧迫"],
            tint: .red.opacity(0.95),
            imageName: "jyti_CO2",
            scoreSummary: "极高依赖",
            recommendation: "强烈建议尽快寻求戒烟门诊与综合干预；告知家人以获得监督与支持，从「可达成的小目标」开始递减。"
        )
    ]
}
