import SwiftUI

/// Main app entry point
@main
struct SanctuaryApp: App {
    /// App delegate for push notifications
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    /// App state
    @State private var appState = AppState.shared

    /// Scene phase for tracking foreground/background
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environment(appState)
                .onAppear {
                    appState.performSecurityCheck()
                }
                .onChange(of: scenePhase) { oldPhase, newPhase in
                    handleScenePhaseChange(from: oldPhase, to: newPhase)
                }
                .alert("Security Warning", isPresented: $appState.shouldShowJailbreakWarning) {
                    Button("I Understand") {
                        appState.dismissSecurityWarning()
                    }
                } message: {
                    Text(appState.securityIssues?.warningMessage ?? "Security issues detected on this device.")
                }
        }
    }

    private func handleScenePhaseChange(from oldPhase: ScenePhase, to newPhase: ScenePhase) {
        switch newPhase {
        case .background:
            appState.didEnterBackground()
        case .active:
            if oldPhase == .background {
                appState.willEnterForeground()
            }
        case .inactive:
            break
        @unknown default:
            break
        }
    }
}

/// Root view that switches based on app state
struct AppRootView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Group {
            switch appState.currentRootView {
            case .onboarding:
                OnboardingCoordinatorView()

            case .login:
                LoginView()

            case .lock:
                LockScreenView()

            case .main:
                MainTabView()
            }
        }
        .animation(.easeInOut, value: appState.currentRootView)
    }
}

/// Main tab view with Dashboard and Settings
struct MainTabView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Label("Dashboard", systemImage: "house.fill")
                }
                .tag(0)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(1)
        }
    }
}
