import SwiftUI
import SwiftData

@main
struct f1App: App {
    @StateObject private var modeManager: ModeManager
    @StateObject private var appViewModel: AppViewModel
    @StateObject private var notificationManager = NotificationManager.shared
    private let storage = StorageController.shared

    init() {
        let sharedModeManager = ModeManager()
        _modeManager = StateObject(wrappedValue: sharedModeManager)
        _appViewModel = StateObject(wrappedValue: AppViewModel(modeManager: sharedModeManager))
    }

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environmentObject(appViewModel)
                .environmentObject(modeManager)
                .environmentObject(notificationManager)
                .modelContainer(storage.container)
                .preferredColorScheme(appViewModel.isDarkTheme ? .dark : .light)
                .onAppear {
                    notificationManager.requestAuthorization()
                    notificationManager.scheduleDangerReminder()
                }
        }
    }
}
