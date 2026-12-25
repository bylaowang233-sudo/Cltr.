import SwiftUI
import SwiftData

struct ProfileResetView: View {
    @EnvironmentObject private var app: AppViewModel
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CheckinRecord.date, order: .reverse) private var checkins: [CheckinRecord]
    @Query(sort: \JournalRecord.date, order: .reverse) private var journalRecords: [JournalRecord]
    @State private var showConfirm = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: "trash.fill")
                    .font(.headline)
                    .frame(width: 40, height: 40)
                    .background(.thinMaterial)
                    .cornerRadius(12)

                VStack(alignment: .leading, spacing: 2) {
                    Text("清除所有数据")
                        .font(.subheadline.bold())
                    Text("重开建，恢复到最初状态")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            Button {
                showConfirm = true
            } label: {
                Text("清除全部数据")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .foregroundStyle(.white)
                    .background(Color.red)
                    .cornerRadius(14)
            }
            .buttonStyle(.plain)
            .alert("确认清除所有数据？", isPresented: $showConfirm) {
                Button("取消", role: .cancel) {}
                Button("清除", role: .destructive) {
                    clearAllData()
                }
            } message: {
                Text("这会删除打卡、日记、连续天数、金币、等级等所有本地数据，无法恢复。")
            }
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(18)
    }

    private func clearAllData() {
        for record in checkins { modelContext.delete(record) }
        for record in journalRecords { modelContext.delete(record) }
        try? modelContext.save()
        app.resetAllDataState()
        app.syncStreakDaysFromCheckins(context: modelContext)
        app.showToast("已清空所有数据，欢迎重新开始")
    }
}
