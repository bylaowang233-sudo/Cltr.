import SwiftUI

struct ToastOverlayView: View {
    let message: String?

    var body: some View {
        if let message {
            Text(message)
                .font(.subheadline.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.black.opacity(0.82))
                .clipShape(Capsule())
                .shadow(color: .black.opacity(0.22), radius: 12, x: 0, y: 6)
                .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale))
        }
    }
}

struct ReactionSheetView: View {
    @Environment(\.dismiss) private var dismiss

    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.title2.bold())

            Text(subtitle)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("知道了") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .presentationDetents([.medium])
    }
}
