import SwiftUI
import Combine

struct JSTIQuizView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modeAccentColor) private var modeAccentColor
    @StateObject private var vm = JSTIQuizViewModel()
    @State private var showGallery = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                if vm.isFinished, let result = vm.result {
                    JSTIResultView(result: result) {
                        vm.reset()
                    } showGalleryAction: {
                        showGallery = true
                    }
                } else {
                    JSTIQuestionView(
                        questionIndex: vm.currentIndex,
                        totalCount: vm.questions.count,
                        question: vm.currentQuestion,
                        selectedIndex: vm.selectedAnswer
                    ) { index in
                        vm.select(index)
                    }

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
            .navigationTitle("JSTI 人格测试")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(isPresented: $showGallery) {
                JSTIGalleryView(highlightTitle: vm.result?.title)
            }
        }
    }
}

private final class JSTIQuizViewModel: ObservableObject {
    @Published var currentIndex = 0
    @Published var answers: [Int?] = Array(repeating: nil, count: JSTIQuizData.questions.count)
    @Published var result: JSTIResult?

    let questions = JSTIQuizData.questions

    init() {
        if let score = PersonalityAlmanacStore.shared.lastScore(for: .jsti) {
            let lo = questions.count
            let hi = questions.count * 4
            if (lo...hi).contains(score) {
                result = JSTIQuizData.result(for: score)
            } else {
                PersonalityAlmanacStore.shared.clearLastScore(for: .jsti)
            }
        }
    }

    var currentQuestion: JSTIQuestion { questions[currentIndex] }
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
        result = JSTIQuizData.result(for: total)
        if let r = result {
            PersonalityAlmanacStore.shared.recordUnlocked(title: r.title, kind: .jsti)
            PersonalityAlmanacStore.shared.saveLastScore(total, kind: .jsti)
        }
    }

    func reset() {
        PersonalityAlmanacStore.shared.clearLastScore(for: .jsti)
        currentIndex = 0
        answers = Array(repeating: nil, count: questions.count)
        result = nil
    }
}

private struct JSTIQuestionView: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let questionIndex: Int
    let totalCount: Int
    let question: JSTIQuestion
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

private struct JSTIResultView: View {
    let result: JSTIResult
    let retryAction: () -> Void
    let showGalleryAction: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 12) {
                    if let imageName = result.imageName {
                        Image(imageName)
                            .resizable()
                            .renderingMode(.original)
                            .scaledToFit()
                            .frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                            .shadow(radius: 12)
                    } else {
                        Image(systemName: result.symbol)
                            .font(.system(size: 72, weight: .bold))
                            .foregroundStyle(result.tint)
                            .padding()
                    }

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
                        Text("测试报告")
                            .font(.headline.bold())
                        Spacer()
                        Text(result.scoreRange)
                            .font(.caption.bold())
                            .foregroundStyle(result.tint)
                    }

                    HStack(spacing: 8) {
                        Text("核心特征")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(result.tint.opacity(0.12))
                            .foregroundStyle(result.tint)
                            .cornerRadius(999)
                        Text(result.coreTrait)
                            .font(.caption)
                            .foregroundStyle(.secondary)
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

struct JSTIGalleryView: View {
    @Environment(\.dismiss) private var dismiss

    var highlightTitle: String?

    private let items = JSTIQuizData.allGalleryProfiles

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                    ForEach(items, id: \.title) { item in
                        NavigationLink(value: item.title) {
                            jstiGalleryCell(item: item, isHighlight: item.title == highlightTitle)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle("JSTI 人格图鉴")
            .navigationDestination(for: String.self) { title in
                if let profile = JSTIQuizData.profile(forTitle: title) {
                    JSTIProfileDetailView(result: profile)
                } else {
                    Text("未找到该人格")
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
    private func jstiGalleryCell(item: JSTIResult, isHighlight: Bool) -> some View {
        let unlocked = PersonalityAlmanacStore.shared.unlockedTitles(for: .jsti).contains(item.title)
        VStack(spacing: 10) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if let imageName = item.imageName {
                        Image(imageName)
                            .resizable()
                            .renderingMode(.original)
                            .scaledToFit()
                            .frame(height: 120)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    } else {
                        Image(systemName: item.symbol)
                            .font(.system(size: 36, weight: .bold))
                            .foregroundStyle(item.tint)
                            .frame(maxWidth: .infinity, minHeight: 120)
                            .background(item.tint.opacity(0.12))
                            .cornerRadius(16)
                    }
                }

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

private struct JSTIProfileDetailView: View {
    let result: JSTIResult

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Group {
                    if let imageName = result.imageName {
                        Image(imageName)
                            .resizable()
                            .renderingMode(.original)
                            .scaledToFit()
                            .frame(maxHeight: 280)
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                            .shadow(radius: 12)
                    } else {
                        Image(systemName: result.symbol)
                            .font(.system(size: 80, weight: .bold))
                            .foregroundStyle(result.tint)
                            .frame(maxWidth: .infinity, minHeight: 200)
                            .background(result.tint.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                    }
                }

                VStack(spacing: 8) {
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

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("人格介绍")
                            .font(.headline.bold())
                        Spacer()
                        Text(result.scoreRange)
                            .font(.caption.bold())
                            .foregroundStyle(result.tint)
                    }

                    HStack(spacing: 8) {
                        Text("核心特征")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(result.tint.opacity(0.12))
                            .foregroundStyle(result.tint)
                            .cornerRadius(999)
                        Text(result.coreTrait)
                            .font(.caption)
                            .foregroundStyle(.secondary)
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

private struct JSTIQuestion {
    let text: String
    let options: [JSTIOption]
}

private struct JSTIOption {
    let icon: String
    let text: String
    let score: Int
}

private struct JSTIResult {
    let title: String
    let subtitle: String
    let detail: String
    let tags: [String]
    let tint: Color
    let symbol: String
    let imageName: String?
    let scoreRange: String
    let recommendation: String
    let coreTrait: String
}

private enum JSTIQuizData {
    static let questions: [JSTIQuestion] = [
        .init(text: "近一周里，你主动搜索敏感/刺激内容的次数？", options: [
            .init(icon: "1", text: "基本没有", score: 1),
            .init(icon: "2", text: "偶尔一两次", score: 2),
            .init(icon: "3", text: "一周多次", score: 3),
            .init(icon: "4", text: "几乎每天", score: 4)
        ]),
        .init(text: "独处无聊时，你通常首先想到的打发方式是？", options: [
            .init(icon: "A", text: "运动、学习、家务等线下事情", score: 1),
            .init(icon: "B", text: "看剧、游戏等较健康娱乐", score: 2),
            .init(icon: "C", text: "刷短视频，常被擦边内容吸引", score: 3),
            .init(icon: "D", text: "直接找刺激内容", score: 4)
        ]),
        .init(text: "性幻想或画面在脑海里冒出来时，你通常？", options: [
            .init(icon: "A", text: "很快察觉并转移注意力", score: 1),
            .init(icon: "B", text: "会飘过，但不太纠缠", score: 2),
            .init(icon: "C", text: "会反复强化，越想越兴奋", score: 3),
            .init(icon: "D", text: "很难刹车，容易直接跟着走", score: 4)
        ]),
        .init(text: "睡前使用手机的习惯更接近？", options: [
            .init(icon: "A", text: "不带上床，定时放下", score: 1),
            .init(icon: "B", text: "偶尔超时，但能收住", score: 2),
            .init(icon: "C", text: "经常刷到很晚，容易擦边", score: 3),
            .init(icon: "D", text: "越晚越想看刺激内容", score: 4)
        ]),
        .init(text: "你是否存在专门收藏擦边/涩情链接或账号？", options: [
            .init(icon: "A", text: "没有", score: 1),
            .init(icon: "B", text: "有过，但很少打开", score: 2),
            .init(icon: "C", text: "有，而且会定期翻看", score: 3),
            .init(icon: "D", text: "很多，越囤越难离开", score: 4)
        ]),
        .init(text: "算法推荐给你擦边内容时，你会？", options: [
            .init(icon: "A", text: "不感兴趣，直接划走", score: 1),
            .init(icon: "B", text: "会看两眼，但不深陷", score: 2),
            .init(icon: "C", text: "经常点进去看顺着往下刷", score: 3),
            .init(icon: "D", text: "主动训练算法多推给自己", score: 4)
        ]),
        .init(text: "当压力很大、焦虑时，你更常见的应对是？", options: [
            .init(icon: "A", text: "运动、倾诉、写下来", score: 1),
            .init(icon: "B", text: "吃喝、睡觉、分散注意", score: 2),
            .init(icon: "C", text: "刷网逃避，常滑向刺激内容", score: 3),
            .init(icon: "D", text: "直接用刺激内容宣泄", score: 4)
        ]),
        .init(text: "破戒/冲动行为之后，你更常见的感受是？", options: [
            .init(icon: "A", text: "立刻复盘、调整计划", score: 1),
            .init(icon: "B", text: "有点懊恼，但很快恢复", score: 2),
            .init(icon: "C", text: "想补偿或再来一次", score: 3),
            .init(icon: "D", text: "连续失控，越陷越深", score: 4)
        ]),
        .init(text: "你对“自控”的感觉更接近？", options: [
            .init(icon: "A", text: "比较稳，能主动管理", score: 1),
            .init(icon: "B", text: "有时稳，有时会滑", score: 2),
            .init(icon: "C", text: "经常被冲动带着走", score: 3),
            .init(icon: "D", text: "已经很难单靠意志力扛住", score: 4)
        ]),
        .init(text: "起床后第一件事更接近？", options: [
            .init(icon: "A", text: "计划、打卡、天气、任务", score: 1),
            .init(icon: "B", text: "偶尔会摸手机，但能控制", score: 2),
            .init(icon: "C", text: "常常直接刷短视频", score: 3),
            .init(icon: "D", text: "先找刺激内容再说", score: 4)
        ]),
        .init(text: "当你看到较暴露的穿着或画面时，你的反应？", options: [
            .init(icon: "A", text: "礼貌移开视线", score: 1),
            .init(icon: "B", text: "扫一眼就过去", score: 2),
            .init(icon: "C", text: "会脑补并继续看", score: 3),
            .init(icon: "D", text: "忍不住盯着追看", score: 4)
        ]),
        .init(text: "你对未来一年自控与戒色的信心？", options: [
            .init(icon: "A", text: "比较有信心，方法已经有了", score: 1),
            .init(icon: "B", text: "需要监督与工具", score: 2),
            .init(icon: "C", text: "走一步看一步", score: 3),
            .init(icon: "D", text: "不太相信自己能改", score: 4)
        ])
    ]

    static func result(for totalScore: Int) -> JSTIResult {
        switch totalScore {
        case 6...9:
            return .init(title: "圣人", subtitle: "你属于非常稳定的自控型", detail: "你对诱因的识别和切断都比较快，日常里更像是主动管理自己节奏的人。继续保持你的结构感，你会越走越稳。", tags: ["稳定", "克制", "自控"], tint: .green, symbol: "checkmark.seal.fill", imageName: "圣人", scoreRange: "总分 6–9", recommendation: "保持你现在的规律和边界，继续用计划、复盘和低诱因环境巩固优势。", coreTrait: "极强自控、反应快、稳定性高")
        case 10...13:
            return .init(title: "榜样", subtitle: "你是比较成熟的进阶型", detail: "你已经形成了比较清晰的应对方式，虽然偶尔会波动，但整体方向是越来越好。你很适合继续用计划和记录来强化习惯。", tags: ["成熟", "进阶", "稳定"], tint: .blue, symbol: "rosette", imageName: "榜样", scoreRange: "总分 10–13", recommendation: "继续保持记录、运动和定时收手机的流程，把已形成的好习惯固化下来。", coreTrait: "成熟进阶、会用工具稳住自己")
        case 14...16:
            return .init(title: "智者", subtitle: "你有判断力，也有思考后的行动力", detail: "你不是靠冲劲硬顶，而是更会看清局面、调整环境和节奏。这个类型的人一旦建立流程，进步会很明显。", tags: ["判断力", "理性", "流程"], tint: .cyan, symbol: "brain.head.profile", imageName: "智者", scoreRange: "总分 14–16", recommendation: "把你的判断力继续工具化，固定使用‘离开现场—切换动作—记录触发’三步法会很适合你。", coreTrait: "判断清晰、善于调整节奏")
        case 17...19:
            return .init(title: "和尚", subtitle: "偏克制、偏规整，习惯用流程稳住自己", detail: "你更像通过纪律和规矩来保护自己的人。适合固定作息、固定提醒和固定替代动作，越规律越能降低波动。", tags: ["规律", "节制", "秩序"], tint: .orange, symbol: "person.fill.checkmark", imageName: "和尚", scoreRange: "总分 17–19", recommendation: "继续把你的规则固定下来，尤其是睡前、独处和高危时段，尽量让流程替你工作。", coreTrait: "讲秩序、靠规则保护自己")
        case 20...21:
            return .init(title: "老爹", subtitle: "你有点成熟压迫感，通常能扛住事", detail: "你遇事更倾向于压住、处理、继续前进。虽然有时会累，但你的风格是稳住现场，而不是被情绪牵走。", tags: ["成熟", "扛事", "稳"], tint: .brown, symbol: "person.crop.circle.badge.checkmark", imageName: "老爹", scoreRange: "总分 20–21", recommendation: "别只靠硬扛，给自己安排固定恢复动作，比如运动、休息和复盘，避免疲劳后失守。", coreTrait: "能扛事、责任感强")
        case 22...23:
            return .init(title: "西格玛", subtitle: "独立、冷静、边界感强", detail: "你不太喜欢被外界牵着走，更倾向于按自己的节奏活。对于冲动和诱因，你的优势是能保持距离，但也别忘了稳定输出。", tags: ["独立", "边界", "冷静"], tint: .purple, symbol: "globe.asia.australia.fill", imageName: "西格玛", scoreRange: "总分 22–23", recommendation: "继续保持你的边界感，但也要主动设计生活节律，避免‘太自由’反而让自己松掉。", coreTrait: "独立冷静、边界感强")
        case 24...25:
            return .init(title: "笑川", subtitle: "有点摆烂倾向，但也有自己的逻辑", detail: "你偶尔会用‘算了’来处理压力，表面看起来轻松，内里其实也在承受波动。你适合用更简单直接的规则来减少内耗。", tags: ["摆烂", "轻松", "内耗"], tint: .mint, symbol: "face.smiling.fill", imageName: "笑川", scoreRange: "总分 24–25", recommendation: "别把‘算了’当默认选项，给自己设更简单的最低标准，先稳住再谈进步。", coreTrait: "表面轻松、内里有波动")
        case 26...27:
            return .init(title: "野人", subtitle: "冲动更强，习惯还没完全驯化", detail: "你现在更像在和本能拉扯，环境一放松就容易滑回去。别急着追求高标准，先把触发源隔离，再慢慢建立新习惯。", tags: ["本能", "拉扯", "重建"], tint: .red, symbol: "flame.fill", imageName: "野人", scoreRange: "总分 26–27", recommendation: "先做止损：减少触发源、缩短高危独处时间、建立替代动作，别急着和冲动硬拼。", coreTrait: "冲动偏强、需要先重建习惯")
        default:
            return .init(title: "小电影欣赏者", subtitle: "当前更容易被刺激内容牵着走", detail: "你的测试结果显示，诱因对你的影响仍然比较强。不要自责，先从减少触发、缩短独处高危时间、建立替代动作开始。", tags: ["高风险", "触发强", "先止损"], tint: .red, symbol: "eye.fill", imageName: "小电影欣赏者", scoreRange: "总分 28+", recommendation: "先止损，不要跟冲动讲道理；优先切换场景、降低独处时长、清理高危入口。", coreTrait: "高风险，先止损再恢复")
        }
    }

    private static let galleryRepresentativeScores = [7, 11, 15, 18, 21, 23, 25, 27, 28]

    static var allGalleryProfiles: [JSTIResult] {
        galleryRepresentativeScores.map { result(for: $0) }
    }

    static func profile(forTitle title: String) -> JSTIResult? {
        allGalleryProfiles.first { $0.title == title }
    }
}
