import SwiftUI

struct RecoveryQuizView: View {
    @EnvironmentObject private var app: AppViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modeAccentColor) private var modeAccentColor

    let category: String

    @State private var currentIndex = 0
    @State private var selectedOptionIndex: Int?
    @State private var totalScore = 0

    private var recoveryCategory: RecoveryCategory? {
        recoveryCategories.first(where: { $0.id == category })
    }

    private var questions: [QuizQuestion] {
        recoveryCategory?.questions ?? []
    }

    private var currentQuestion: QuizQuestion? {
        guard questions.indices.contains(currentIndex) else { return nil }
        return questions[currentIndex]
    }

    var body: some View {
        NavigationStack {
            Group {
                if let recoveryCategory, let currentQuestion {
                    VStack(spacing: 16) {
                        Text("\(recoveryCategory.emoji) \(recoveryCategory.name)")
                            .font(.caption.bold())
                            .foregroundStyle(modeAccentColor)

                        Text("问题 \(currentIndex + 1) / \(questions.count)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Text(currentQuestion.question)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)

                        VStack(spacing: 12) {
                            ForEach(Array(currentQuestion.options.enumerated()), id: \.offset) { index, option in
                                Button {
                                    selectedOptionIndex = index
                                } label: {
                                    HStack(spacing: 12) {
                                        Text(option.icon)
                                        Text(option.text)
                                            .multilineTextAlignment(.leading)
                                        Spacer()
                                        if selectedOptionIndex == index {
                                            Image(systemName: "checkmark.circle.fill")
                                                .foregroundStyle(modeAccentColor)
                                        }
                                    }
                                    .padding()
                                    .background(.thinMaterial)
                                    .clipShape(RoundedRectangle(cornerRadius: 16))
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        Button(currentIndex == questions.count - 1 ? "完成评估" : "下一题") {
                            submitAnswer(for: currentQuestion)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(selectedOptionIndex == nil)
                    }
                    .padding()
                } else {
                    ContentUnavailableView("恢复评估不可用", systemImage: "questionmark.circle")
                }
            }
            .navigationTitle("恢复评估")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }

    private func submitAnswer(for question: QuizQuestion) {
        guard let selectedOptionIndex else { return }

        totalScore += question.options[selectedOptionIndex].score

        if currentIndex == questions.count - 1 {
            let averageScore = Double(totalScore) / Double(max(questions.count, 1))
            let summary: String
            switch averageScore {
            case ..<2:
                summary = "恢复还在起步，先稳住节奏。"
            case ..<3.5:
                summary = "状态在回升，继续保持。"
            default:
                summary = "恢复表现不错，继续巩固。"
            }

            app.showRecoveryQuiz = false
            app.currentRecoveryCategory = nil
            app.showToast(summary)
            dismiss()
        } else {
            currentIndex += 1
            self.selectedOptionIndex = nil
        }
    }
}
