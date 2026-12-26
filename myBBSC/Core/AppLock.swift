import SwiftUI
import LocalAuthentication

/// Sperrt die App mit Face ID (oder Touch ID bzw. Gerätecode), solange jemand angemeldet ist.
@MainActor
final class AppLock: ObservableObject {
    @Published var isLocked = false
    @Published var message: String?
    private var isAsking = false

    static var enabled: Bool { UserDefaults.standard.object(forKey: "faceIDLock") as? Bool ?? true }

    /// Ob das Gerät Face ID, Touch ID oder einen Gerätecode hat.
    static var available: Bool { LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) }

    /// Name für die Beschriftung: "Face ID", "Touch ID" oder "Gerätecode".
    static var methodName: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        switch context.biometryType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        default: return "Gerätecode"
        }
    }

    func lock() {
        guard AppLock.enabled, AppLock.available else { return }
        isLocked = true
        message = nil
    }

    func unlock() async {
        guard isLocked, !isAsking else { return }
        guard AppLock.enabled, AppLock.available else { isLocked = false; return }
        isAsking = true
        defer { isAsking = false }
        do {
            let ok = try await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: "myBBSC entsperren")
            if ok { isLocked = false }
        } catch {
            message = "Entsperren abgebrochen."
        }
    }
}

struct LockView: View {
    @EnvironmentObject var lock: AppLock
    @EnvironmentObject var store: AppStore

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Image("figuren").resizable().scaledToFit().frame(width: 220).accessibilityHidden(true)
            Text("myBBSC ist gesperrt").font(.system(size: 20, weight: .semibold))
            if let message = lock.message {
                Text(message).font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            Button {
                Task { await lock.unlock() }
            } label: {
                Label("Mit \(AppLock.methodName) entsperren", systemImage: "faceid")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Theme.button, in: RoundedRectangle(cornerRadius: 14))
            }
            Button("Ausloggen") {
                store.logout()
                lock.isLocked = false
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Theme.danger)
            Spacer()
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.white)
        .task { await lock.unlock() }
    }
}
