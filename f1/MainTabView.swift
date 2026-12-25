import SwiftUI

struct MainTabView: View {
    @EnvironmentObject private var app: AppViewModel
    @EnvironmentObject private var modeManager: ModeManager
    @State private var showModeSelection = false

    var body: some View {
        ZStack {
            TabView(selection: $app.selectedTab) {
            NavigationStack { HomeView() }
                .tabItem { Label(app.modeConfig.title, systemImage: app.modeConfig.icon) }
                .tag(AppTab.home)

            NavigationStack { ProgressScreenView() }
                .tabItem { Label("战绩", systemImage: "chart.line.uptrend.xyaxis") }
                .tag(AppTab.progress)

            NavigationStack { JournalView() }
                .tabItem { Label("日记", systemImage: "book.pages") }
                .tag(AppTab.journal)

            NavigationStack { ToolsView() }
                .tabItem { Label("工具", systemImage: "wrench.and.screwdriver") }
                .tag(AppTab.tools)

            NavigationStack { ProfileView() }
                .tabItem { Label("我的", systemImage: "person.crop.circle") }
                .tag(AppTab.profile)
            }
        }
    }
}
