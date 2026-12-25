import Foundation
import SwiftUI

/// 各模式 10 题上瘾测评（与其它模式数据隔离，由 `modeStore` 存取）
enum BattlePlanQuizData {
    static func questions(for mode: AddictionMode) -> [QuizQuestion] {
        switch mode {
        case .nofap: return nofap
        case .smoking: return smoking
        case .alcohol: return alcohol
        }
    }

    private static let opt = { (a: String, b: String, c: String, d: String) -> [QuizOption] in
        [
            .init(icon: "1", text: a, score: 1),
            .init(icon: "2", text: b, score: 2),
            .init(icon: "3", text: c, score: 3),
            .init(icon: "4", text: d, score: 4)
        ]
    }

    private static let nofap: [QuizQuestion] = [
        .init(question: "最近一周，主动找刺激内容的频率？", options: opt("几乎没有", "一两次", "好几次", "几乎每天")),
        .init(question: "独处无聊时，念头往哪飘？", options: opt("能拉回正事", "偶尔飘一下", "经常往那边想", "基本直奔刺激")),
        .init(question: "睡前刷手机，最后常停在哪类内容？", options: opt("能按时收", "偶尔超时", "经常擦边", "越晚越想看")),
        .init(question: "压力一大，第一反应更接近？", options: opt("运动或找人聊", "吃喝睡觉", "刷网逃避", "直接找刺激解压")),
        .init(question: "破戒后的真实感受？", options: opt("立刻复盘调整", "懊恼但能收", "想再来一次", "连续失控")),
        .init(question: "对自控的主观感觉？", options: opt("还行", "有时滑", "常被带走", "单靠意志力很难")),
        .init(question: "收藏/关注擦边账号多吗？", options: opt("没有", "有一点", "不少", "多到像开博物馆")),
        .init(question: "算法推擦边时你的手指？", options: opt("划走", "看两眼", "经常点进去", "还会训练它多推")),
        .init(question: "看到暴露画面时？", options: opt("移开视线", "扫一眼", "脑补继续", "忍不住追看")),
        .init(question: "对未来一年戒色的信心？", options: opt("有方法", "需要监督", "走一步看一步", "不太信自己能改"))
    ]

    private static let smoking: [QuizQuestion] = [
        .init(question: "醒后多久会想点上一根？", options: opt("基本不想", "半小时后", "一小时内", "睁眼就想")),
        .init(question: "一天大概多少根？", options: opt("0 或极偶尔", "1–5", "6–15", "16+ 或停不下来")),
        .init(question: "饭后/咖啡后烟瘾？", options: opt("没有仪式瘾", "偶尔想来一根", "经常必须来", "不来就难受")),
        .init(question: "开会或专注工作时？", options: opt("完全不想", "能忍住", "经常出去抽", "边抽边干")),
        .init(question: "压力大时烟？", options: opt("不用烟扛", "偶尔多抽", "明显增多", "全靠烟顶着")),
        .init(question: "闻到烟味？", options: opt("无感或反感", "有点馋", "很馋", "立刻想加入")),
        .init(question: "戒断半天身体反应？", options: opt("几乎无", "轻微烦躁", "明显焦虑", "坐立难安")),
        .init(question: "是否偷偷藏烟？", options: opt("不藏", "偶尔藏一包", "常备私房烟", "像特工接头")),
        .init(question: "对肺/钱/味道的态度？", options: opt("很在意想戒", "有点在意", "知道但先抽", "先爽再说")),
        .init(question: "别人劝戒烟时？", options: opt("认真听", "敷衍", "逆反更想抽", "当场点一根冷静一下"))
    ]

    private static let alcohol: [QuizQuestion] = [
        .init(question: "一周喝几次？", options: opt("不喝或极少", "1–2 次社交", "3–5 次", "几乎每天")),
        .init(question: "开始喝后停得下来吗？", options: opt("一杯就收", "能自己停", "经常过量", "一喝就断片")),
        .init(question: "心情差时？", options: opt("不喝", "小酌", "明显多喝", "必须喝到位")),
        .init(question: "独自在家喝吗？", options: opt("从不", "偶尔小酒", "经常自己喝", "冰箱像酒吧")),
        .init(question: "第二天后悔频率？", options: opt("从不", "偶尔", "经常", "每次都说最后一杯")),
        .init(question: "对酒精依赖的自我感觉？", options: opt("没有", "有一点", "比较明显", "已经很难停")),
        .init(question: "社交场合拒酒能力？", options: opt("轻松拒", "能拒一半", "常被劝倒", "谁劝都喝")),
        .init(question: "藏酒或瞒着喝？", options: opt("没有", "偶尔", "经常", "专业级 stealth")),
        .init(question: "身体信号（胃/肝/睡眠）？", options: opt("没感觉", "偶尔不适", "经常不适", "医生都摇头")),
        .init(question: "想戒酒的认真程度？", options: opt("随便问问", "想试试", "很认真", "再喝要出事"))
    ]
}

enum BattlePlanEngine {
    /// 总分 10–40；按分数分三档。轻度与重度目标天数已对调，中度不变（戒色 30/14/7，戒烟 15/7/3，戒酒 60/25/10）。
    static func outcome(mode: AddictionMode, score: Int) -> (badge: String, targetDays: Int, summary: String) {
        let tier: Int
        if score <= 16 {
            tier = 0
        } else if score <= 26 {
            tier = 1
        } else {
            tier = 2
        }
        let target = targetDays(mode: mode, tier: tier)
        let badge = badge(mode: mode, tier: tier)
        let summary = humor(mode: mode, tier: tier, targetDays: target)
        return (badge, target, summary)
    }

    private static func targetDays(mode: AddictionMode, tier: Int) -> Int {
        switch mode {
        case .nofap: return [30, 14, 7][tier]
        case .smoking: return [15, 7, 3][tier]
        case .alcohol: return [60, 25, 10][tier]
        }
    }

    private static func badge(mode: AddictionMode, tier: Int) -> String {
        let t = ["轻度 · 还能抢救", "中度 · 得动真格", "重度 · 别硬扛单刷"][tier]
        switch mode {
        case .nofap: return "色瘾测评 · \(t)"
        case .smoking: return "烟瘾测评 · \(t)"
        case .alcohol: return "酒瘾测评 · \(t)"
        }
    }

    private static func humor(mode: AddictionMode, tier: Int, targetDays: Int) -> String {
        switch (mode, tier) {
        case (.nofap, 0):
            return "系统判定：你属于「偶尔上头型」。就像手机通知，关一下就能安静——说明还能靠自律翻盘。作战方针：先定 \(targetDays) 天，把大脑从「随时刷新」改成「定时关机」。"
        case (.nofap, 1):
            return "系统叹气：你这瘾有点像外卖红包，明知道套路还是忍不住点。你属于「经常上头型」。别跟算法比狠，跟环境比懒——\(targetDays) 天小长征，先把高危时段焊死。"
        case (.nofap, 2):
            return "系统捂脸：兄弟，这属于「念头开派对」级别。再拖下去，意志力要申请劳动仲裁了。别自责，先止损：\(targetDays) 天硬目标，先把手指从「搜索」键上掰下来。"
        case (.smoking, 0):
            return "肺发来感谢信：你这烟瘾还算「礼貌型」，说明还能谈。作战计划 \(targetDays) 天，把「饭后一根」改成「饭后散步」，让尼古丁知道谁才是老板。"
        case (.smoking, 1):
            return "打火机想辞职：你这属于「社交+压力双料烟民」。烟盒比你闹钟还准时。接下来 \(targetDays) 天，把「点烟」换成「点矿泉水」，让嘴忙起来别忙错方向。"
        case (.smoking, 2):
            return "烟灰缸都满了：重度烟瘾不是意志力问题，是身体在喊停。别逞强单刷，\(targetDays) 天目标先保命式减量，能少一根是一根，赢了再开嘲讽模式。"
        case (.alcohol, 0):
            return "肝脏点头：你这酒量像「偶尔应酬型」，还算清醒。\(targetDays) 天作战：把「喝一杯放松」升级成「跑两圈放松」，别让酒精当唯一解压阀。"
        case (.alcohol, 1):
            return "冰箱沉默：中度酒瘾就像自动续费会员，不知不觉扣光状态。\(targetDays) 天计划——少整「最后一杯」，多整「明天不后悔」。"
        case (.alcohol, 2):
            return "宿醉写检讨：说明身体已经在抗议了。别跟酒桌比面子，\(targetDays) 天先保命式戒酒，真·战友是水和睡眠，不是酒杯。"
        default:
            return "测评完成。作战目标 \(targetDays) 天，按进度条一天一天啃。"
        }
    }
}
