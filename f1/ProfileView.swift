import SwiftUI
import SwiftData
import PhotosUI
import UIKit

struct ProfileView: View {
    @EnvironmentObject private var app: AppViewModel
    @Environment(\.modeAccentColor) private var modeAccentColor
    @StateObject private var notificationManager = NotificationManager.shared
    @Query(sort: \CheckinRecord.date, order: .reverse) private var checkins: [CheckinRecord]
    @Query(sort: \JournalRecord.date, order: .reverse) private var journalRecords: [JournalRecord]
    @State private var dangerTime = Date()
    @State private var draftName: String = ""
    @State private var showNameEditor = false
    @State private var isShowingPhotoPicker = false
    @State private var selectedImageData: Data?
    @State private var expandedLogIDs: Set<UUID> = []
    @State private var showBattlePlanSheet = false

    private var profilePlanStreakDays: Int {
        let modeRecords = checkins.filter { $0.belongsTo(mode: app.mode) }
        return CheckinStreakCalculator.consecutivePositiveStreak(records: modeRecords)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    Button {
                        isShowingPhotoPicker = true
                    } label: {
                        avatarView
                    }
                    .buttonStyle(.plain)
                    .sheet(isPresented: $isShowingPhotoPicker) {
                        PhotoPicker { data in
                            guard let data else { return }
                            selectedImageData = data
                            AvatarStorage.shared.save(imageData: data)
                            app.userAvatarIsCustom = true
                        }
                    }

                    Button {
                        draftName = app.userName
                        showNameEditor = true
                    } label: {
                        Text(app.userName)
                            .font(.title2.bold())
                            .foregroundStyle(.primary)
                    }
                    .buttonStyle(.plain)
                    .alert("修改用户名", isPresented: $showNameEditor) {
                        TextField("输入用户名", text: $draftName)
                        Button("取消", role: .cancel) {}
                        Button("保存") {
                            let trimmed = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !trimmed.isEmpty else { return }
                            app.userName = trimmed
                        }
                    } message: {
                        Text("请输入新的用户名")
                    }

                    Text(title(for: app.level))
                        .foregroundStyle(modeAccentColor)
                }
                .padding(.top)

                XPBarView(xp: app.xp, level: app.level)

                HStack(spacing: 12) {
                    StatPill(value: "\(profilePlanStreakDays)", label: "连续天数")
                    StatPill(value: "\(app.level)", label: "等级")
                    StatPill(value: "\(app.coin)", label: "金币")
                    StatPill(value: "\(app.protectionCards)", label: "保护卡")
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 12) {
                    Text("设置").font(.headline.bold())

                    Button {
                        showBattlePlanSheet = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "target")
                                .font(.headline)
                                .frame(width: 40, height: 40)
                                .background(modeAccentColor.opacity(0.18))
                                .cornerRadius(12)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("作战计划").font(.subheadline.bold())
                                Text(
                                    app.battlePlanActive && app.battlePlanTargetDays > 0
                                        ? "进行中：\(min(profilePlanStreakDays, app.battlePlanTargetDays))/\(app.battlePlanTargetDays) 天"
                                        : "上瘾测评与目标天数"
                                )
                                .font(
                                    app.battlePlanActive && app.battlePlanTargetDays > 0
                                        ? .caption
                                        : AppKaiFont.font(size: 18)
                                )
                                .foregroundStyle(
                                    app.battlePlanActive && app.battlePlanTargetDays > 0
                                        ? Color.secondary
                                        : app.modeKaiBodyTextColor
                                )
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(.thinMaterial)
                        .cornerRadius(18)
                    }
                    .buttonStyle(.plain)
                    .sheet(isPresented: $showBattlePlanSheet) {
                        BattlePlanFlowView()
                    }

                    Button {
                        app.showReactionSheet = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "square.grid.2x2.fill")
                                .font(.headline)
                                .frame(width: 40, height: 40)
                                .background(.thinMaterial)
                                .cornerRadius(12)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("模式选择").font(.subheadline.bold())
                                Text(app.modeConfig.title)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(.thinMaterial)
                        .cornerRadius(18)
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            Image(systemName: "bell.fill")
                                .font(.headline)
                                .frame(width: 40, height: 40)
                                .background(.thinMaterial)
                                .cornerRadius(12)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("危险时段提醒").font(.subheadline.bold())
                                Text("自定义提醒时间").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }

                        DatePicker(
                            "提醒时间",
                            selection: $dangerTime,
                            displayedComponents: .hourAndMinute
                        )
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .onChange(of: dangerTime) { _, newValue in
                            let calendar = Calendar.current
                            notificationManager.dangerReminderHour = calendar.component(.hour, from: newValue)
                            notificationManager.dangerReminderMinute = calendar.component(.minute, from: newValue)
                            notificationManager.dangerReminderEnabled = true
                            notificationManager.scheduleDangerReminder()
                        }

                        Toggle("启用提醒", isOn: Binding(
                            get: { notificationManager.dangerReminderEnabled },
                            set: { newValue in
                                notificationManager.dangerReminderEnabled = newValue
                                notificationManager.scheduleDangerReminder()
                            }
                        ))
                        .tint(modeAccentColor)
                    }
                    .padding()
                    .background(.thinMaterial)
                    .cornerRadius(18)

                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            Image(systemName: "moon.fill")
                                .font(.headline)
                                .frame(width: 40, height: 40)
                                .background(.thinMaterial)
                                .cornerRadius(12)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("深色模式").font(.subheadline.bold())
                                Text("护眼更适合夜晚使用").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { app.isDarkTheme },
                                set: { app.isDarkTheme = $0 }
                            ))
                            .labelsHidden()
                            .tint(modeAccentColor)
                        }
                    }
                    .padding()
                    .background(.thinMaterial)
                    .cornerRadius(18)
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("失败记录").font(.headline.bold())
                        Spacer()
                        Text("最近 5 条")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if app.failureLogs.isEmpty {
                        Text("暂无失败记录")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        ForEach(app.failureLogs.prefix(5)) { log in
                            FailureLogRow(
                                log: log,
                                isExpanded: expandedLogIDs.contains(log.id),
                                toggleExpanded: {
                                    if expandedLogIDs.contains(log.id) {
                                        expandedLogIDs.remove(log.id)
                                    } else {
                                        expandedLogIDs.insert(log.id)
                                    }
                                }
                            )
                        }
                    }
                }
                .padding(.horizontal)

                ProfileResetView()
                    .padding(.horizontal)
            }
            .padding(.bottom)
        }
        .navigationTitle("我的")
        .onAppear {
            let calendar = Calendar.current
            var components = DateComponents()
            components.hour = notificationManager.dangerReminderHour
            components.minute = notificationManager.dangerReminderMinute
            dangerTime = calendar.date(from: components) ?? .now
            draftName = app.userName
            if app.userAvatarIsCustom, let data = AvatarStorage.shared.load() {
                selectedImageData = data
            }
        }
    }

    private var avatarView: some View {
        Group {
            if app.userAvatarIsCustom, let data = selectedImageData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: app.userAvatar)
                    .font(.system(size: 44))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 88, height: 88)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
    }

    private func title(for level: Int) -> String {
        switch level {
        case 0..<2: return "意志力觉醒者"
        case 2..<4: return "初级戒士"
        case 4..<6: return "高级戒者"
        case 6..<8: return "大师级戒圣"
        default: return "肉身成圣"
        }
    }
}

private struct PhotoPicker: UIViewControllerRepresentable {
    let completion: (Data?) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration(photoLibrary: .shared())
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(completion: completion)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let completion: (Data?) -> Void
        init(completion: @escaping (Data?) -> Void) { self.completion = completion }
        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else {
                completion(nil)
                return
            }
            provider.loadObject(ofClass: UIImage.self) { image, _ in
                let data = (image as? UIImage)?.jpegData(compressionQuality: 0.9)
                DispatchQueue.main.async { self.completion(data) }
            }
        }
    }
}

private struct StatPill: View {
    @Environment(\.modeAccentColor) private var modeAccentColor
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(modeAccentColor)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.thinMaterial)
        .cornerRadius(16)
    }
}

private struct FailureLogRow: View {
    let log: FailureLogEntry
    let isExpanded: Bool
    let toggleExpanded: () -> Void

    var body: some View {
        Button(action: toggleExpanded) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(log.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(log.reason)
                        .font(.caption.bold())
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 8) {
                    Text("清零前连续 \(log.streakBeforeReset) 天")
                        .font(.caption2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.red.opacity(0.12))
                        .cornerRadius(8)
                    Text("金币变化 \(log.coinDelta)")
                        .font(.caption2)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.yellow.opacity(0.12))
                        .cornerRadius(8)
                    Spacer()
                }

                if isExpanded {
                    Text("这次记录发生前，你已经连续坚持了 \(log.streakBeforeReset) 天，本次金币变化为 \(log.coinDelta)。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding()
            .background(.thinMaterial)
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }
}
