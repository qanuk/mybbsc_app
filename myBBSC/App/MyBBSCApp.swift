import SwiftUI

@main
struct MyBBSCApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .tint(Theme.button)
                .toggleStyle(BrandToggleStyle())
                .preferredColorScheme(.light)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: AppStore

    var body: some View {
        if store.isLoggedIn {
            MainTabs()
        } else {
            LoginView()
        }
    }
}

struct MainTabs: View {
    var body: some View {
        TabView {
            NavigationStack { TermineView() }
                .tabItem { Label("Termine", systemImage: "calendar") }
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
