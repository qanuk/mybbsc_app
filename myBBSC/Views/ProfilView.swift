import SwiftUI

struct ProfilView: View {
    @EnvironmentObject var store: AppStore
    @AppStorage("faceIDLock") private var faceIDLock = true
    @AppStorage("departureReminder") private var departureReminder = true
    @State private var draft = MockData.profile
    @State private var showType = false
    @State private var saved = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        Text(initials)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 56, height: 56)
                            .background(Theme.button, in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(draft.first) \(draft.last)").font(.system(size: 22, weight: .bold))
                            Text(draft.role).font(.system(size: 13)).foregroundStyle(Theme.muted)
                        }
                    }
                    SectionLabel("Meine Daten")
                    HStack(spacing: 10) {
                        LabeledField(label: "Vorname", text: $draft.first)
                        LabeledField(label: "Nachname", text: $draft.last)
                    }
                    LabeledField(label: "Adresse", text: $draft.address)
                    HStack(spacing: 10) {
                        LabeledField(label: "PLZ", text: $draft.zip, keyboard: .numberPad)
                        LabeledField(label: "Wohnort", text: $draft.city)
                    }
                    LabeledField(label: "E-Mail", text: $draft.email, keyboard: .emailAddress)
                    HStack(spacing: 10) {
                        LabeledField(label: "Handynummer", text: $draft.phone, keyboard: .phonePad)
                        MenuField(label: "T-Shirt Größe", selection: $draft.shirt, options: ["XS", "S", "M", "L", "XL", "XXL"])
                    }
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Anmeldeart").font(.system(size: 12)).foregroundStyle(Theme.muted)
                            Text(draft.registrationType).font(.system(size: 15, weight: .semibold))
                        }
                        Spacer()
                        Button("Ändern") { showType = true }.buttonStyle(SmallButtonStyle())
                    }
                    .card(padding: 12)

                    ToggleRow(title: "Erinnerung 24 Std. vor Abfahrt", icon: "bell", isOn: $departureReminder)
                        .onChange(of: departureReminder) { _, _ in Reminders.sync(store.events) }

                    if AppLock.available {
                        ToggleRow(title: "Mit \(AppLock.methodName) entsperren", icon: "faceid", isOn: $faceIDLock)
                    }

                    NavigationLink {
                        EinstellungenView()
                    } label: {
                        HStack {
                            Label("Standardwerte Stunden", systemImage: "gearshape").font(.system(size: 15, weight: .semibold))
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                        }
                        .card(.white)
                    }
                    .buttonStyle(.plain)

                    if saved {
                        Text("Gespeichert.").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.joinedText)
                    }
                }
                .padding(20)
            }
            FooterBar {
                Button("Ausloggen") { store.logout() }
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.danger)
                    .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
            } right: {
                Button("Speichern") {
                    store.save(draft)
                    saved = true
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .foregroundStyle(Theme.ink)
        .navigationTitle("Profil")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if let profile = store.profile { draft = profile } }
        .onChange(of: draft) { _, _ in saved = false }
        .sheet(isPresented: $showType) { AnmeldeartSheet(current: draft.registrationType).presentationDetents([.medium, .large]) }
    }

    private var initials: String {
        String(draft.first.prefix(1) + draft.last.prefix(1)).uppercased()
    }
}

/// Die Anmeldeart ändert niemand selbst: Die Nachricht geht per E-Mail an das Büro.
struct AnmeldeartSheet: View {
    let current: String
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var type = "Werkstudent"
    @State private var message = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SheetHeader(title: "Anmeldeart ändern")
            Text("Deine Nachricht geht per E-Mail an info@hoersaal-events.de. Die Änderung wird dann in Datev vorgenommen.")
                .font(.system(size: 14))
            MenuField(label: "Gewünschte Anmeldeart", selection: $type, options: ["Kurzfristig", "Minijob", "Werkstudent"])
            LabeledArea(label: "Nachricht", text: $message, placeholder: "z. B. Ich möchte meine Anmeldeart von \(current) auf Werkstudent ändern", lines: 3)
            HStack(spacing: 10) {
                Button("Abbrechen") { dismiss() }.buttonStyle(SecondaryButtonStyle())
                Button("Absenden") {
                    store.requestRegistrationType(type, message: message)
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .foregroundStyle(Theme.ink)
    }
}

/// Standardwerte für neue Stunden-Einträge (Q Timesheet: Meine Einstellungen).
struct EinstellungenView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var draft = HourDefaults()

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Diese Werte sind bei jedem neuen Eintrag vorausgefüllt.").font(.system(size: 13)).foregroundStyle(Theme.muted)
                    HStack(spacing: 10) {
                        LabeledField(label: "Start", text: $draft.start, keyboard: .numbersAndPunctuation)
                        LabeledField(label: "Ende", text: $draft.end, keyboard: .numbersAndPunctuation)
                    }
                    HStack(spacing: 10) {
                        NumberField(label: "Pause (Std.)", value: $draft.pause)
                        NumberField(label: "Reisezeit (Std.)", value: $draft.travel)
                    }
                    ToggleRow(title: "Standardmäßig Fahrer", icon: "car", isOn: $draft.driver)
                    HStack(spacing: 10) {
                        MenuField(label: "Arbeitsort", selection: $draft.place, options: store.places)
                        MenuField(label: "Aufgabe", selection: $draft.task, options: store.tasks)
                    }
                    LabeledField(label: "Beschreibung", text: $draft.note, placeholder: "Standardtext für neue Einträge")
                }
                .padding(20)
            }
            FooterBar {
                Button("Abbrechen") { dismiss() }.buttonStyle(SecondaryButtonStyle())
            } right: {
                Button("Speichern") {
                    store.defaults = draft
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .foregroundStyle(Theme.ink)
        .navigationTitle("Standardwerte Stunden")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { draft = store.defaults }
    }
}
