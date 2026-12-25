import SwiftUI

struct ModeSelectionView: View {
    @EnvironmentObject private var app: AppViewModel
    @EnvironmentObject private var modeManager: ModeManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(AddictionMode.allCases, id: \.self) { mode in
                        ModeSelectionRow(
                            mode: mode,
                            isSelected: modeManager.currentMode == mode,
                            action: { selectMode(mode) }
                        )
                    }
                }
                .padding()
            }
            .navigationTitle("模式选择")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private func selectMode(_ mode: AddictionMode) {
        app.saveModeData()
        modeManager.switchMode(mode)
        app.loadModeDataIfNeeded()
        dismiss()
    }
}

private struct ModeSelectionRow: View {
    @EnvironmentObject private var app: AppViewModel
    let mode: AddictionMode
    let isSelected: Bool
    let action: () -> Void

    private var config: ModeConfig { mode.config }
    private var rowAccent: Color { mode.uiAccentColor(isDark: app.isDarkTheme) }
    private var subtitle: String {
        mode == .nofap ? "适合当前的数据和习惯戒除场景" : "独立数据空间，可自由切换"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                iconView
                titleView
                Spacer()
                selectionIndicator
            }
            .padding()
            .background(rowBackground)
            .overlay(rowBorder)
            .cornerRadius(18)
        }
        .buttonStyle(.plain)
    }

    private var iconView: some View {
        Image(systemName: config.icon)
            .font(.title2)
            .frame(width: 44, height: 44)
            .background(rowAccent.opacity(0.14))
            .foregroundStyle(rowAccent)
            .cornerRadius(14)
    }

    private var titleView: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(config.title)
                .font(.headline.bold())
                .foregroundStyle(.primary)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var selectionIndicator: some View {
        if isSelected {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(rowAccent)
        }
    }

    @ViewBuilder
    private var rowBackground: some View {
        if isSelected {
            rowAccent.opacity(0.12)
        } else {
            Rectangle().fill(.thinMaterial)
        }
    }

    private var rowBorder: some View {
        RoundedRectangle(cornerRadius: 18)
            .stroke(borderColor, lineWidth: 1)
    }

    private var borderColor: Color {
        isSelected ? rowAccent.opacity(0.35) : .clear
    }
}
