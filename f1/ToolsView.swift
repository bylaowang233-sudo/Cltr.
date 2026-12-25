import SwiftUI

struct ToolsView: View {
    @EnvironmentObject private var app: AppViewModel
    @State private var showJSTIQuiz = false
    @State private var showJYTIQuiz = false
    @State private var showJSTIGallery = false
    @State private var showJYTIGallery = false
    @State private var showJJTIQuiz = false
    @State private var showJJTIGallery = false
    @State private var almanacRefreshTick = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header

                MeditationHubSection()

                if app.mode == .smoking {
                    JYTIEntryCard {
                        showJYTIQuiz = true
                    }
                    PersonalityAlmanacQuickLink(
                        title: "JYTI 人格图鉴",
                        kind: .jyti,
                        totalCount: 15,
                        refreshTick: almanacRefreshTick
                    ) {
                        showJYTIGallery = true
                    }
                } else if app.mode == .alcohol {
                    JJTIEntryCard {
                        showJJTIQuiz = true
                    }
                    PersonalityAlmanacQuickLink(
                        title: "JJTI 人格图鉴",
                        kind: .jjti,
                        totalCount: 12,
                        refreshTick: almanacRefreshTick
                    ) {
                        showJJTIGallery = true
                    }
                } else {
                    JSTIEntryCard {
                        showJSTIQuiz = true
                    }
                    PersonalityAlmanacQuickLink(
                        title: "JSTI 人格图鉴",
                        kind: .jsti,
                        totalCount: 9,
                        refreshTick: almanacRefreshTick
                    ) {
                        showJSTIGallery = true
                    }
                }

                BreathingToolView()
            }
            .padding(.vertical)
        }
        .navigationTitle(app.mode.magazineScreenTitle)
        .sheet(isPresented: $showJSTIQuiz) {
            JSTIQuizView()
        }
        .sheet(isPresented: $showJYTIQuiz) {
            JYTIQuizView()
        }
        .sheet(isPresented: $showJSTIGallery) {
            JSTIGalleryView(highlightTitle: nil)
        }
        .sheet(isPresented: $showJYTIGallery) {
            JYTIGalleryView(highlightTitle: nil)
        }
        .sheet(isPresented: $showJJTIQuiz) {
            JJTIQuizView()
        }
        .sheet(isPresented: $showJJTIGallery) {
            JJTIGalleryView(highlightTitle: nil)
        }
        .onChange(of: showJSTIQuiz) { _, isOpen in
            if !isOpen { almanacRefreshTick &+= 1 }
        }
        .onChange(of: showJYTIQuiz) { _, isOpen in
            if !isOpen { almanacRefreshTick &+= 1 }
        }
        .onChange(of: showJSTIGallery) { _, isOpen in
            if !isOpen { almanacRefreshTick &+= 1 }
        }
        .onChange(of: showJYTIGallery) { _, isOpen in
            if !isOpen { almanacRefreshTick &+= 1 }
        }
        .onChange(of: showJJTIQuiz) { _, isOpen in
            if !isOpen { almanacRefreshTick &+= 1 }
        }
        .onChange(of: showJJTIGallery) { _, isOpen in
            if !isOpen { almanacRefreshTick &+= 1 }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(app.mode.magazineScreenTitle).font(.title2.bold())
            Text("这里放一些真正能在关键时刻帮上忙的功能").foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
    }
}

private struct PersonalityAlmanacQuickLink: View {
    let title: String
    let kind: PersonalityQuizKind
    let totalCount: Int
    let refreshTick: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: "square.grid.2x2")
                    .font(.subheadline.bold())
                Spacer()
                Text("已解锁 \(PersonalityAlmanacStore.shared.unlockedTitles(for: kind).count)/\(totalCount)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(Color(uiColor: .secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
        .id("\(kind.rawValue)-\(refreshTick)")
    }
}

private struct JYTIEntryCard: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(LinearGradient(colors: [modeAccentColor.opacity(0.92), Color.orange.opacity(0.68)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 58, height: 58)
                    Image(systemName: "lungs.fill")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("JYTI 戒烟体质")
                        .font(.headline.bold())
                    Text("12 道题，根据吸烟习惯与认知，匹配 15 种体质画像之一")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(uiColor: .secondarySystemBackground))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
            .cornerRadius(18)
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
    }
}

private struct JJTIEntryCard: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(LinearGradient(colors: [modeAccentColor.opacity(0.92), Color.purple.opacity(0.55)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 58, height: 58)
                    Image(systemName: "wineglass.fill")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("JJTI 戒酒体质")
                        .font(.headline.bold())
                    Text("14 道题，根据饮酒习惯与身体反应，匹配 12 种体质画像之一")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(uiColor: .secondarySystemBackground))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
            .cornerRadius(18)
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
    }
}

private struct JSTIEntryCard: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(LinearGradient(colors: [modeAccentColor.opacity(0.92), Color.blue.opacity(0.72)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 58, height: 58)
                    Image(systemName: "person.text.rectangle")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("JSTI 人格测试")
                        .font(.headline.bold())
                    Text("根据你的习惯和反应，测出更接近哪一类人格")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(uiColor: .secondarySystemBackground))
            .overlay(
                RoundedRectangle(cornerRadius: 18)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 1)
            )
            .cornerRadius(18)
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
    }
}

private struct BreathingToolView: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    @State private var isRunning = false
    @State private var currentPhaseIndex = 0
    @State private var phaseSeconds = 4
    @State private var secondsRemaining = 4
    @State private var timer: Timer?
    @State private var scale: CGFloat = 1.0
    @State private var ringProgress: Double = 0.0

    private let phases = ["吸气", "停顿", "呼气"]
    private let cycleOptions = [4, 5, 6, 8]

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 4) {
                Text("呼吸练习").font(.headline.bold())
                Text("选择节奏，跟随动画完成一轮深呼吸")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Picker("节奏", selection: $phaseSeconds) {
                ForEach(cycleOptions, id: \.self) { seconds in
                    Text("\(seconds) 秒").tag(seconds)
                }
            }
            .pickerStyle(.segmented)
            .disabled(isRunning)

            ZStack {
                Circle()
                    .stroke(Color.primary.opacity(0.10), lineWidth: 14)
                    .frame(width: 156, height: 156)
                Circle()
                    .trim(from: 0, to: ringProgress)
                    .stroke(
                        modeAccentColor,
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 156, height: 156)
                    .animation(.linear(duration: 1), value: ringProgress)

                Circle()
                    .fill(LinearGradient(colors: [modeAccentColor.opacity(0.2), modeAccentColor.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 112, height: 112)
                    .scaleEffect(scale)
                    .animation(.easeInOut(duration: Double(phaseSeconds)), value: scale)

                VStack(spacing: 5) {
                    Image(systemName: "lungs.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(modeAccentColor)
                    Text(phases[currentPhaseIndex])
                        .font(.headline.bold())
                        .foregroundStyle(.primary)
                    Text("\(secondsRemaining)s")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                }
            }

            Text(phaseHint)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(minHeight: 20)

            Button(isRunning ? "停止" : "开始") {
                if isRunning {
                    stopBreathingCycle()
                } else {
                    startBreathingCycle()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(Color(uiColor: .secondarySystemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
        .cornerRadius(24)
        .padding(.horizontal)
        .onDisappear { stopBreathingCycle() }
        .onChange(of: phaseSeconds) { _, newValue in
            secondsRemaining = newValue
            ringProgress = 0
            if isRunning {
                stopBreathingCycle()
                startBreathingCycle()
            }
        }
    }

    private var phaseHint: String {
        switch currentPhaseIndex {
        case 0: return "缓慢吸气，感受胸腔扩张"
        case 1: return "短暂停留，保持稳定"
        default: return "缓慢呼气，把紧张放掉"
        }
    }

    private func startBreathingCycle() {
        stopBreathingCycle()
        isRunning = true
        currentPhaseIndex = 0
        secondsRemaining = phaseSeconds
        ringProgress = 0
        animatePhase(for: 0)

        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            guard isRunning else { return }
            if secondsRemaining > 1 {
                secondsRemaining -= 1
                let elapsed = Double(phaseSeconds - secondsRemaining)
                ringProgress = min(max(elapsed / Double(phaseSeconds), 0), 1)
            } else {
                currentPhaseIndex = (currentPhaseIndex + 1) % phases.count
                secondsRemaining = phaseSeconds
                ringProgress = 0
                animatePhase(for: currentPhaseIndex)
            }
        }
    }

    private func animatePhase(for index: Int) {
        switch index {
        case 0:
            withAnimation(.easeInOut(duration: Double(phaseSeconds))) {
                scale = 1.18
            }
        case 1:
            withAnimation(.linear(duration: Double(phaseSeconds))) {
                scale = 1.18
            }
        default:
            withAnimation(.easeInOut(duration: Double(phaseSeconds))) {
                scale = 1.0
            }
        }
    }

    private func stopBreathingCycle() {
        timer?.invalidate()
        timer = nil
        isRunning = false
        secondsRemaining = phaseSeconds
        ringProgress = 0
        scale = 1.0
    }
}

private struct BreathingPhase {
    let title: String
    let duration: String
    let detail: String
}
