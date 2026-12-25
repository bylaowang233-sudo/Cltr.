import AVFoundation
import Combine
import SwiftUI
import UIKit

// MARK: - 资源说明（随包体分发）
// 图片：森林、小溪来自 Unsplash；瀑布来自 Pexels；寺庙来自 Unsplash（可免费用于应用展示，请保留来源习惯）。
// 音效：Mixkit 免费音效预览 MP3，许可见 https://mixkit.co/license/#sfxFree

enum MeditationScene: String, CaseIterable, Identifiable {
    case forest
    case stream
    case waterfall
    case temple

    var id: String { rawValue }

    var title: String {
        switch self {
        case .forest: return "森林"
        case .stream: return "小溪"
        case .waterfall: return "瀑布"
        case .temple: return "寺庙"
        }
    }

    var detail: String {
        switch self {
        case .forest: return "林间鸟鸣"
        case .stream: return "水流潺潺"
        case .waterfall: return "水声轰鸣"
        case .temple: return "钟声悠远"
        }
    }

    private func bundledURL(resource: String, ext: String) -> URL? {
        if let u = Bundle.main.url(forResource: resource, withExtension: ext, subdirectory: "MeditationMedia") { return u }
        return Bundle.main.url(forResource: resource, withExtension: ext)
    }

    var imageURL: URL? { bundledURL(resource: rawValue, ext: "jpg") }
    var audioURL: URL? { bundledURL(resource: rawValue, ext: "mp3") }
}

@MainActor
final class MeditationAudioPlayer: ObservableObject {
    @Published private(set) var isPlaying = false
    @Published private(set) var loadFailed = false

    private var player: AVAudioPlayer?

    func start(scene: MeditationScene) {
        stop()
        loadFailed = false
        guard let url = scene.audioURL else {
            loadFailed = true
            return
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            let p = try AVAudioPlayer(contentsOf: url)
            p.numberOfLoops = -1
            p.volume = 0.85
            p.prepareToPlay()
            p.play()
            player = p
            isPlaying = true
        } catch {
            loadFailed = true
        }
    }

    func toggle() {
        guard let p = player else { return }
        if p.isPlaying {
            p.pause()
            isPlaying = false
        } else {
            p.play()
            isPlaying = true
        }
    }

    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

private struct MeditationSceneThumbnail: View {
    let scene: MeditationScene

    var body: some View {
        ZStack {
            if let url = scene.imageURL, let ui = UIImage(contentsOfFile: url.path) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
            } else {
                LinearGradient(
                    colors: [Color.gray.opacity(0.35), Color.gray.opacity(0.12)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Image(systemName: "photo")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct MeditationHubSection: View {
    @Environment(\.modeAccentColor) private var modeAccentColor

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("冥想放松")
                    .font(.headline.bold())
                Spacer()
            }

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(MeditationScene.allCases) { scene in
                    NavigationLink {
                        MeditationSessionView(scene: scene)
                    } label: {
                        sceneCell(scene)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding()
        .background(Color(uiColor: .secondarySystemBackground))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
        .cornerRadius(24)
        .padding(.horizontal)
    }

    private func sceneCell(_ scene: MeditationScene) -> some View {
        ZStack(alignment: .bottomLeading) {
            MeditationSceneThumbnail(scene: scene)
                .frame(height: 118)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.primary.opacity(0.08), lineWidth: 1)
                )

            LinearGradient(
                colors: [.black.opacity(0.65), .black.opacity(0.05)],
                startPoint: .bottom,
                endPoint: .center
            )
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(scene.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                Text(scene.detail)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.88))
            }
            .padding(10)
        }
        .shadow(color: modeAccentColor.opacity(0.12), radius: 8, y: 4)
    }
}

struct MeditationSessionView: View {
    let scene: MeditationScene
    @Environment(\.dismiss) private var dismiss
    @StateObject private var audio = MeditationAudioPlayer()
    @State private var showMissingResource = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if let url = scene.imageURL, let ui = UIImage(contentsOfFile: url.path) {
                Image(uiImage: ui)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .blur(radius: 0.5)
            } else {
                Color(red: 0.12, green: 0.14, blue: 0.18).ignoresSafeArea()
            }

            LinearGradient(
                colors: [.black.opacity(0.55), .black.opacity(0.1), .black.opacity(0.65)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.backward.circle.fill")
                            .font(.title)
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.white.opacity(0.92))
                    }
                    .accessibilityLabel("返回")
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer()

                VStack(spacing: 10) {
                    Text(scene.title)
                        .font(.title.bold())
                        .foregroundStyle(.white)
                    Text(scene.detail)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))

                    if audio.loadFailed {
                        Text("无法加载音效文件")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }

                    Button {
                        if audio.loadFailed {
                            audio.start(scene: scene)
                        } else {
                            audio.toggle()
                        }
                    } label: {
                        Label(audio.isPlaying ? "暂停" : "播放", systemImage: audio.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title2.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.white.opacity(0.22))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28)
                }
                .padding(.bottom, 36)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            if scene.imageURL == nil || scene.audioURL == nil {
                showMissingResource = true
            }
            audio.start(scene: scene)
        }
        .onDisappear {
            audio.stop()
        }
        .alert("资源缺失", isPresented: $showMissingResource) {
            Button("好", role: .cancel) {}
        } message: {
            Text("未找到 \(scene.title) 的图片或音频，请确认 MeditationMedia 已加入 App 包。")
        }
    }
}
