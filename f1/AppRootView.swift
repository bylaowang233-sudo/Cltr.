import SwiftUI

struct AppRootView: View {
    @EnvironmentObject private var app: AppViewModel
    @EnvironmentObject private var modeManager: ModeManager

    var body: some View {
        ZStack(alignment: .top) {
            if app.isDarkTheme {
                Color(red: 0.11, green: 0.05, blue: 0.20)
                    .ignoresSafeArea()
            } else if let background = app.mode.rootChromeBackground(isDarkTheme: false) {
                background
                    .ignoresSafeArea()
            }

            Group {
                MainTabView()
                    .sheet(isPresented: $app.showRecoveryQuiz) {
                        RecoveryQuizView(category: app.currentRecoveryCategory ?? "brain")
                    }
                    .sheet(isPresented: $app.showReactionSheet) {
                        ModeSelectionView()
                    }
            }

            VStack {
                ToastOverlayView(message: app.toast?.text)
                    .padding(.top, 16)
                Spacer()
            }
        }
        .preferredColorScheme(app.isDarkTheme ? .dark : .light)
        .environment(\.modeAccentColor, app.modeAccentColor)
        .animation(.easeInOut, value: app.toast)
        .onChange(of: modeManager.currentMode) { _, _ in
            app.saveModeData()
            app.loadModeDataIfNeeded()
        }
    }
}
