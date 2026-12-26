import SwiftUI
import UserNotifications

@main
struct MyBBSCApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var lock = AppLock()

    init() {
        UNUserNotificationCenter.current().delegate = NotificationPresenter.shared
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(lock)
                .tint(Theme.button)
                .toggleStyle(BrandToggleStyle())
                .preferredColorScheme(.light)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: AppStore
    @EnvironmentObject var lock: AppLock
    @Environment(\.scenePhase) private var scenePhase
    @State private var checkedStart = false

    var body: some View {
        Group {
            if store.isLoggedIn {
                // Der Inhalt bleibt geladen, die Sperre liegt nur darüber.
                MainTabs().overlay { if lock.isLocked { LockView() } }
            } else {
                LoginView()
            }
        }
        .onAppear {
            // Beim Start mit gespeicherter Anmeldung zuerst entsperren.
            if !checkedStart {
                checkedStart = true
                if store.isLoggedIn { lock.lock() }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background, store.isLoggedIn { lock.lock() }
        }
    }
}

struct MainTabs: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        TabView {
            NavigationStack { TermineView() }
                .tabItem { Label("Termine", systemImage: "calendar") }
                .badge(store.guideNagCount)
            NavigationStack { StundenView() }
                .tabItem { Label("Stunden", systemImage: "clock") }
            NavigationStack { UrlaubView() }
                .tabItem { Label("Urlaub", systemImage: "sun.max") }
            NavigationStack { FAQView() }
                .tabItem { Label("FAQ", systemImage: "questionmark.circle") }
            NavigationStack { ProfilView() }
                .tabItem { Label("Profil", systemImage: "person") }
        }
    }
}
