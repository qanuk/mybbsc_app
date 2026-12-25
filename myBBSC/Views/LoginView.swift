import SwiftUI

/// Anmelden im Look von bierbachelor.com: heller Kopf mit Wortmarke und Figuren, blauer Streifen, oranger Knopf.
struct LoginView: View {
    @EnvironmentObject var store: AppStore
    @State private var user = ""
    @State private var password = ""
    @AppStorage("keepLoggedIn") private var keepLoggedIn = true
    @AppStorage("useMock") private var useMock = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(spacing: 14) {
                    Image("wortmarke").resizable().scaledToFit().frame(width: 190)
                        .accessibilityLabel("Bier Bachelor")
                    Image("figuren").resizable().scaledToFit().frame(width: 250)
                        .accessibilityHidden(true)
                }
                .padding(.top, 70)
                .frame(maxWidth: .infinity)
                .background(Theme.pale)

                VStack(alignment: .leading, spacing: 4) {
                    Text("myBBSC").font(.system(size: 30, weight: .medium))
                    Text("Anmeldung mit deinem Zugang von bierbachelor.com").font(.system(size: 14, weight: .medium))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 28)
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.brand)

                VStack(spacing: 14) {
                    LabeledField(label: "Benutzername oder E-Mail", text: $user, placeholder: "max@example.com", keyboard: .emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    LabeledField(label: "Passwort", text: $password, placeholder: "Passwort", secure: true)
                    ToggleRow(title: "Angemeldet bleiben", isOn: $keepLoggedIn)
                    #if DEBUG
                    ToggleRow(title: "Beispieldaten verwenden (nur Test)", isOn: $useMock)
                    #endif

                    if let error = store.loginError {
                        Text(error).font(.system(size: 13)).foregroundStyle(Theme.danger)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        Task { await store.login(user: user, password: password) }
                    } label: {
                        Text(store.isBusy ? "BITTE WARTEN" : "ANMELDEN")
                            .font(.system(size: 15, weight: .semibold))
                            .kerning(0.4)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Theme.orange, in: RoundedRectangle(cornerRadius: 6))
                    }
                    .disabled(store.isBusy)

                    Link("Passwort vergessen?", destination: URL(string: "https://www.bierbachelor.com/wp-login.php?action=lostpassword")!)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.button)

                    Text("hörsaal event UG (haftungsbeschränkt)")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                        .padding(.top, 24)
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 20)
            }
        }
        .ignoresSafeArea(edges: .top)
        .background(Color.white)
    }
}
