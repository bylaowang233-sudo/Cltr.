import SwiftUI
import UIKit

/// 楷书：优先 Kaiti SC / 华文楷体，缺失时用系统衬线
enum AppKaiFont {
    static func font(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let names = ["Kaiti SC", "STKaiti", "Kaiti TC"]
        for name in names where UIFont(name: name, size: size) != nil {
            var f = Font.custom(name, size: size)
            if weight != .regular { f = f.weight(weight) }
            return f
        }
        return .system(size: size, weight: weight, design: .serif)
    }
}

struct StreakRingView: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let days: Int
    let goal: Int

    var progress: Double { min(Double(days) / Double(max(goal, 1)), 1.0) }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().stroke(Color.primary.opacity(0.10), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(LinearGradient(colors: [modeAccentColor, modeAccentColor.opacity(0.45)], startPoint: .topLeading, endPoint: .bottomTrailing), style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 4) {
                    Text("\(days)").font(.system(size: 52, weight: .bold))
                    Text("天 · 没破戒").foregroundStyle(.secondary)
                    Text("目标 \(goal) 天").font(.caption2).foregroundStyle(.secondary)
                }
            }
            .frame(width: 210, height: 210)
        }
        .padding(.top, 8)
    }
}

struct MotivationCardView: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let sectionTitle: String
    let text: String
    let refreshAction: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(sectionTitle).font(.caption.bold()).foregroundStyle(modeAccentColor)
                Spacer()
                Button("🔄", action: refreshAction)
            }
            Text(text)
                .font(.body.weight(.medium))
                .lineSpacing(4)
                .foregroundStyle(.primary)
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 20).fill(Color(uiColor: .secondarySystemBackground)))
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(LinearGradient(colors: [modeAccentColor.opacity(0.55), modeAccentColor.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        )
        .cornerRadius(20)
        .padding(.horizontal)
    }
}

struct TaskCardView: View {
    @Binding var task: TaskItem
    let onToggle: () -> Void

    var body: some View {
        Button {
            let wasCompleted = task.isCompleted
            task.isCompleted.toggle()
            if !wasCompleted { onToggle() }
        } label: {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 8)
                    .fill(task.isCompleted ? Color.accentColor.opacity(0.95) : Color.primary.opacity(0.06))
                    .frame(width: 24, height: 24)
                    .overlay(Text(task.isCompleted ? "✓" : "").foregroundStyle(.white).font(.caption.bold()))
                VStack(alignment: .leading, spacing: 2) {
                    Text(task.title).font(.subheadline.bold()).strikethrough(task.isCompleted)
                    Text(task.subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text("+\(task.xp) XP").font(.caption.bold()).foregroundStyle(.yellow)
            }
            .padding()
            .background(Color(uiColor: .secondarySystemBackground))
            .cornerRadius(16)
            .opacity(task.isCompleted ? 0.65 : 1)
        }
        .buttonStyle(.plain)
    }
}

struct SectionHeaderView: View {
    let title: String
    var actionTitle: String? = nil

    var body: some View {
        HStack {
            Text(title).font(.headline.bold())
            Spacer()
            if let actionTitle { Text(actionTitle).font(.caption.bold()).foregroundStyle(.blue) }
        }
        .padding(.horizontal)
    }
}

struct XPBarView: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let xp: Int
    let level: Int

    private var currentLevelTarget: Int {
        max(level, 1) * 100
    }

    private var progress: Double {
        Double(xp) / Double(currentLevelTarget)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Lv.\(level)")
                    .font(.headline.bold())
                Spacer()
                Text("\(xp)/\(currentLevelTarget) XP")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: progress)
                .tint(modeAccentColor)

            Text("距离下一级还差 \(max(currentLevelTarget - xp, 0)) XP")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(18)
        .padding(.horizontal)
    }
}

struct RecoverySummaryCard: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.bold())
                Text(value)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "waveform.path.ecg")
                .foregroundStyle(.purple)
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(16)
    }
}

struct MilestoneRowView: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let days: Int
    let milestone: MilestoneItem

    private var isUnlocked: Bool { days >= milestone.targetDays }
    private var progress: Double { min(Double(days) / Double(max(milestone.targetDays, 1)), 1.0) }

    private var mainIcon: String {
        switch milestone.targetDays {
        case 3: return "sparkles"
        case 7: return "flame.fill"
        case 14: return "shield.lefthalf.filled"
        case 30: return "crown.fill"
        case 90: return "star.circle.fill"
        default: return "trophy.fill"
        }
    }

    private var accentIcon: String {
        switch milestone.targetDays {
        case 3: return "leaf.fill"
        case 7: return "bolt.fill"
        case 14: return "checkmark.shield.fill"
        case 30: return "wand.and.stars"
        case 90: return "rosette"
        default: return "medal.fill"
        }
    }

    private var tint: Color {
        switch milestone.targetDays {
        case 3: return modeAccentColor
        case 7: return .orange
        case 14: return .blue
        case 30: return .purple
        case 90: return .yellow
        default: return .green
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(isUnlocked ? AnyShapeStyle(LinearGradient(colors: [tint.opacity(0.95), tint.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(Color(uiColor: .tertiarySystemBackground)))
                    .frame(width: 60, height: 60)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(isUnlocked ? tint.opacity(0.35) : Color.primary.opacity(0.08), lineWidth: 1)
                    )

                Image(systemName: mainIcon)
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(isUnlocked ? .white : .primary)
                    .offset(x: -7, y: -6)

                Image(systemName: accentIcon)
                    .font(.caption.bold())
                    .foregroundStyle(isUnlocked ? .white.opacity(0.92) : .secondary)
                    .padding(5)
                    .background(isUnlocked ? Color.black.opacity(0.18) : Color.clear)
                    .clipShape(Circle())
                    .offset(x: 10, y: 10)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(milestone.title)
                        .font(.subheadline.bold())
                    if isUnlocked {
                        Text("已解锁")
                            .font(.caption2.bold())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(tint.opacity(0.16))
                            .foregroundStyle(tint)
                            .cornerRadius(999)
                    } else {
                        Text("还差 \(max(milestone.targetDays - days, 0)) 天")
                            .font(.caption2.bold())
                            .foregroundStyle(.secondary)
                    }
                }

                Text(milestone.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                ProgressView(value: progress)
                    .tint(tint)
            }

            Spacer()
        }
        .padding()
        .background(Color(uiColor: .secondarySystemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(isUnlocked ? tint.opacity(0.25) : Color.primary.opacity(0.06), lineWidth: 1)
        )
        .cornerRadius(16)
    }
}

struct SettingsRowView: View {
    let title: String
    let subtitle: String
    let icon: String
    var isToggle: Bool = false
    var isOn: Bool = false
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            action?()
        } label: {
            HStack(spacing: 12) {
                Text(icon)
                    .font(.title3)
                    .frame(width: 36, height: 36)
                    .background(.thinMaterial)
                    .cornerRadius(12)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline.bold())
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if isToggle {
                    Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isOn ? .green : .secondary)
                } else {
                    Image(systemName: "chevron.right")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .background(.thinMaterial)
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }
}
