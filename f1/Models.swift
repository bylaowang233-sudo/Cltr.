import Foundation

enum AppTab: String, CaseIterable, Identifiable {
    case home, progress, journal, tools, profile
    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "主页"
        case .progress: return "战绩"
        case .journal: return "日记"
        case .tools: return "工具"
        case .profile: return "我的"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .progress: return "chart.bar.fill"
        case .journal: return "book.fill"
        case .tools: return "wrench.and.screwdriver.fill"
        case .profile: return "person.fill"
        }
    }
}

struct QuizOption: Identifiable {
    let id = UUID()
    let icon: String
    let text: String
    let score: Int
}

struct QuizQuestion: Identifiable {
    let id = UUID()
    let question: String
    let options: [QuizOption]
}

struct RecoveryCategory: Identifiable {
    let id: String
    let emoji: String
    let name: String
    let questions: [QuizQuestion]
}

let recoveryCategories: [RecoveryCategory] = [
    .init(
        id: "brain",
        emoji: "🧠",
        name: "大脑恢复",
        questions: [
            .init(question: "最近几天，你的注意力状态怎么样？", options: [
                .init(icon: "🌫️", text: "很分散，做事总想切走", score: 1),
                .init(icon: "😐", text: "一般，能做但容易走神", score: 2),
                .init(icon: "🙂", text: "还不错，能稳住一阵", score: 3),
                .init(icon: "⚡", text: "很清晰，专注感明显回来了", score: 4)
            ]),
            .init(question: "面对触发内容时，你的反应更接近哪种？", options: [
                .init(icon: "🧲", text: "几乎立刻被吸过去", score: 1),
                .init(icon: "😮‍💨", text: "会心动，但还能挣扎", score: 2),
                .init(icon: "🛡️", text: "能较快提醒自己停下", score: 3),
                .init(icon: "🧊", text: "基本能冷静划走，不再上头", score: 4)
            ]),
            .init(question: "你最近完成正事后的满足感如何？", options: [
                .init(icon: "🕳️", text: "没什么感觉，还是空", score: 1),
                .init(icon: "📉", text: "偶尔有，但不稳定", score: 2),
                .init(icon: "📈", text: "能感觉到一点踏实感", score: 3),
                .init(icon: "🏆", text: "成就感明显，比以前真实", score: 4)
            ])
        ]
    ),
    .init(
        id: "sleep",
        emoji: "🌙",
        name: "睡眠恢复",
        questions: [
            .init(question: "最近入睡情况怎么样？", options: [
                .init(icon: "🥴", text: "很难睡，脑子停不下来", score: 1),
                .init(icon: "😪", text: "要熬一会儿才能睡", score: 2),
                .init(icon: "🙂", text: "大多时候能正常入睡", score: 3),
                .init(icon: "😴", text: "很快入睡，节奏稳定", score: 4)
            ]),
            .init(question: "你早上醒来后的精神状态更像哪种？", options: [
                .init(icon: "🪫", text: "像没充上电，还是很累", score: 1),
                .init(icon: "🔋", text: "一般般，得缓很久", score: 2),
                .init(icon: "☀️", text: "还可以，能开始做事", score: 3),
                .init(icon: "🚀", text: "清醒干脆，起床不拖泥带水", score: 4)
            ]),
            .init(question: "夜里高危时段的冲动强度变化如何？", options: [
                .init(icon: "🔥", text: "还是最难扛的时间", score: 1),
                .init(icon: "🌡️", text: "有下降，但波动很大", score: 2),
                .init(icon: "🧘", text: "能通过流程稳住自己", score: 3),
                .init(icon: "🛌", text: "明显弱了，睡前更平静", score: 4)
            ])
        ]
    ),
    .init(
        id: "energy",
        emoji: "⚡",
        name: "精力恢复",
        questions: [
            .init(question: "白天的精力续航现在怎么样？", options: [
                .init(icon: "🫠", text: "很差，下午就像被抽空", score: 1),
                .init(icon: "😵", text: "时好时坏，经常掉线", score: 2),
                .init(icon: "💪", text: "基本够用，能撑住一天", score: 3),
                .init(icon: "🏃", text: "明显更足，行动力回来了", score: 4)
            ]),
            .init(question: "运动或出门后，你的状态如何变化？", options: [
                .init(icon: "🪨", text: "变化不大，还是沉", score: 1),
                .init(icon: "🌤️", text: "会好一点，但很快掉回去", score: 2),
                .init(icon: "📈", text: "能明显提神，心情也更稳", score: 3),
                .init(icon: "🔥", text: "像重新启动，整个人都活了", score: 4)
            ]),
            .init(question: "你对日常目标的执行力更接近哪档？", options: [
                .init(icon: "🧱", text: "拖延严重，知道也不想动", score: 1),
                .init(icon: "🐢", text: "能做一点，但容易断", score: 2),
                .init(icon: "🛠️", text: "多数时候能按计划推进", score: 3),
                .init(icon: "🎯", text: "执行很稳，开始有掌控感", score: 4)
            ])
        ]
    )
]

struct TaskItem: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let xp: Int
    var isCompleted: Bool
}

struct MilestoneItem: Identifiable {
    let id = UUID()
    let title: String
    let humor: String
    let subtitle: String
    let targetDays: Int
}

struct JournalEntry: Identifiable {
    let id = UUID()
    let date: Date
    let mood: String
    let urgeLevel: Int
    let content: String
}
