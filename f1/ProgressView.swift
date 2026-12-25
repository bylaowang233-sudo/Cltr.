import SwiftUI

struct HeatmapView: View {
    let checkins: [CheckinRecord]

    private var checkinDays: Set<Date> {
        let calendar = Calendar.current
        return Set(checkins.map { calendar.startOfDay(for: $0.date) })
    }

    private var recentDays: [Date] {
        let calendar = Calendar.current
        return (0..<28).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: .now)
        }.reversed()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("🔥 打卡热力图").font(.subheadline.bold())
                Spacer()
                Text("近28天").font(.caption).foregroundStyle(.secondary)
            }
            let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(recentDays, id: \.self) { day in
                    RoundedRectangle(cornerRadius: 4)
                        .fill(checkinDays.contains(Calendar.current.startOfDay(for: day)) ? Color.purple.opacity(0.75) : Color.white.opacity(0.10))
                        .frame(height: 18)
                }
            }
        }
        .padding()
        .background(.thinMaterial)
        .cornerRadius(20)
        .padding(.horizontal)
    }
}

