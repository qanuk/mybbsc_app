import SwiftUI

/// Anmelden im Look von bierbachelor.com: heller Kopf mit Wortmarke und Figuren, blauer Streifen, oranger Knopf.
struct LoginView: View {
    @EnvironmentObject var store: AppStore
    @State private var user = ""
    @State private var password = ""
    @State private var code = ""
    @AppStorage("keepLoggedIn") private var keepLoggedIn = true
    @AppStorage("saveCredentials") private var saveCredentials = true
    @AppStorage("useMock") private var useMock = false
    @State private var confirmDemo = false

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
                    if store.showCodeField {
                        LabeledField(label: "Code aus der Authenticator-App (nur bei Zwei-Faktor-Anmeldung)", text: $code, placeholder: "123456", keyboard: .numberPad)
                            .textContentType(.oneTimeCode)
                    }
                    ToggleRow(title: "Zugangsdaten merken", isOn: $saveCredentials)
                    ToggleRow(title: "Angemeldet bleiben", isOn: $keepLoggedIn)
                    #if DEBUG
                    ToggleRow(title: "Beispieldaten verwenden (nur Test)", isOn: $useMock)
                    #endif

                    if let error = store.loginError {
                        Text(error).font(.system(size: 13)).foregroundStyle(Theme.danger)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    Button {
                        Task {
                            await store.login(user: user, password: password, code: code)
                            code = ""
                        }
                    } label: {
                        Text(store.isBusy ? "BITTE WARTEN" : "ANMELDEN")
                            .font(.system(size: 15, weight: .semibold))
                            .kerning(0.4)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(Theme.orange, in: RoundedRectangle(cornerRadius: 6))
                    }
                    .disabled(store.isBusy)

                    Button { confirmDemo = true } label: {
                        Text("Demo starten")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.button)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Theme.button))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(store.isBusy)
                    .alert("Demo", isPresented: $confirmDemo) {
                        Button("Verstanden") { store.startDemo() }
                        Button("Abbrechen", role: .cancel) {}
                    } message: {
                        Text("Die Demo zeigt die App mit erfundenen Terminen, Personen und Stunden. Nichts wird gespeichert oder an bierbachelor.com gesendet.")
                    }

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
        .onAppear {
            // Gemerkte Zugangsdaten aus dem iOS-Schlüsselbund vorbelegen.
            if user.isEmpty, let data = Keychain.get("loginUser"), let value = String(data: data, encoding: .utf8) { user = value }
            if password.isEmpty, let data = Keychain.get("loginPassword"), let value = String(data: data, encoding: .utf8) { password = value }
        }
        .onChange(of: saveCredentials) { _, keep in
            if !keep {
                Keychain.set(nil, for: "loginUser")
                Keychain.set(nil, for: "loginPassword")
            }
        }
    }
}
