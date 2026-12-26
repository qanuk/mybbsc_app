import SwiftUI
import EventKit
import EventKitUI

struct SheetHeader: View {
    let title: String
    var subtitle: String? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 22, weight: .bold))
                if let subtitle { Text(subtitle).font(.system(size: 14)).foregroundStyle(Theme.muted) }
            }
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Theme.ink, in: Circle())
            }
            .accessibilityLabel("Schließen")
        }
    }
}

// MARK: - Kontakt

/// Tipp auf einen Namen: Name, Startort, Handynummer in eigener Zeile, darunter Anrufen und WhatsApp gleich groß.
struct KontaktSheet: View {
    let ref: ContactRef
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SheetHeader(title: ref.member.name)

            HStack(spacing: 6) {
                CountPill(text: ref.member.residence ?? "Wohnort nicht angegeben",
                          background: ref.member.pillColor,
                          foreground: ref.member.residence == nil ? Theme.greyPillText : .white)
                ForEach(ref.member.roles, id: \.self) { role in
                    Label { Text(role.label) } icon: { RoleIcon(role: role, size: 14) }
                        .font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Theme.greyPill, in: Capsule())
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Startort").font(.system(size: 11)).foregroundStyle(Theme.muted)
                Text(startText).font(.system(size: 15, weight: .semibold))
            }
            .card(padding: 12)

            VStack(alignment: .leading, spacing: 2) {
                Text("Handynummer").font(.system(size: 11)).foregroundStyle(Theme.muted)
                Text(ref.member.phone).font(.system(size: 20, weight: .bold))
            }
            .card(padding: 12)

            HStack(spacing: 10) {
                Button {
                    if let url = URL(string: Contact.telURL(ref.member.phone)) { openURL(url) }
                } label: { Label("Anrufen", systemImage: "phone") }
                    .buttonStyle(SecondaryButtonStyle())
                Button {
                    if let url = URL(string: Contact.whatsAppURL(ref.member.phone)) { openURL(url) }
                } label: { Label("WA", systemImage: "message") }
                    .buttonStyle(PrimaryButtonStyle())
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .foregroundStyle(Theme.ink)
    }

    private var startText: String {
        guard let found = ref.event.group(of: ref.member.id) else { return "Noch nicht zugeordnet" }
        return ref.event.routeText(found.group)
    }
}

// MARK: - Kalender-Download

struct ExportSheet: View {
    let event: Event
    @State private var showEditor = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SheetHeader(title: "In Kalender speichern")
            VStack(alignment: .leading, spacing: 2) {
                Text("\(event.type.title) \(event.city)").font(.system(size: 15, weight: .semibold))
                Text("\(Fmt.weekdayShort.string(from: event.date)) · Abfahrt \(event.departure) Uhr · Ende \(event.endFrom) – \(event.endTo) Uhr")
                    .font(.system(size: 14)).foregroundStyle(Theme.muted)
            }

            Button { showEditor = true } label: { Label("Apple Kalender (iCal)", systemImage: "square.and.arrow.down") }
                .buttonStyle(PrimaryButtonStyle())

            if let file = CalendarExport.icsFile(for: event) {
                ShareLink(item: file) { Label("Outlook", systemImage: "square.and.arrow.down") }
                    .buttonStyle(SecondaryButtonStyle())
            }

            Text("Der Eintrag enthält Abfahrt, Start und Ende, Start- und Endlocation, dein Team und eine Erinnerung 2 Stunden vor Abfahrt.")
                .font(.system(size: 12)).foregroundStyle(Theme.muted)
            Spacer(minLength: 0)
        }
        .padding(20)
        .foregroundStyle(Theme.ink)
        .sheet(isPresented: $showEditor) { EventEditor(event: event).ignoresSafeArea() }
    }
}

enum CalendarExport {
    static func title(_ event: Event) -> String { "\(event.type.title) \(event.city)" }

    static func notes(_ event: Event) -> String {
        var lines = ["Abfahrt Osnabrück: \(event.departure) Uhr"]
        for group in event.starts {
            let names = group.memberIDs.compactMap { event.member($0)?.first }.joined(separator: ", ")
            lines.append("\(event.routeText(group)), \(group.time) Uhr, Team: \(names)")
        }
        lines.append("Ende: \(event.endFrom) – \(event.endTo) Uhr")
        return lines.joined(separator: "\n")
    }

    /// .ics-Datei für Outlook und andere Kalender.
    static func icsFile(for event: Event) -> URL? {
        let stamp = DateFormatter()
        stamp.locale = Locale(identifier: "en_US_POSIX")
        stamp.timeZone = TimeZone(identifier: "UTC")
        stamp.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        let escaped = notes(event).replacingOccurrences(of: ",", with: "\\,").replacingOccurrences(of: "\n", with: "\\n")
        let lines = [
            "BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//hoersaal events//myBBSC//DE", "BEGIN:VEVENT",
            "UID:mybbsc-\(event.id)@bierbachelor.com",
            "DTSTAMP:\(stamp.string(from: Date()))",
            "DTSTART:\(stamp.string(from: event.startDate))",
            "DTEND:\(stamp.string(from: event.endDate))",
            "SUMMARY:\(title(event))",
            "LOCATION:\(event.starts.first?.location.name ?? event.city)",
            "DESCRIPTION:\(escaped)",
            "BEGIN:VALARM", "TRIGGER:-PT2H", "ACTION:DISPLAY", "DESCRIPTION:\(title(event))", "END:VALARM",
            "END:VEVENT", "END:VCALENDAR"
        ]
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("bier-bachelor-\(event.id).ics")
        do {
            try lines.joined(separator: "\r\n").write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }
}

/// Apple-Dialog "Neuer Termin", vorausgefüllt. Braucht keinen Vollzugriff auf den Kalender.
struct EventEditor: UIViewControllerRepresentable {
    let event: Event
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(dismiss: dismiss) }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let item = EKEvent(eventStore: store)
        item.title = CalendarExport.title(event)
        item.startDate = event.startDate
        item.endDate = event.endDate
        item.location = event.starts.first?.location.name ?? event.city
        item.notes = CalendarExport.notes(event)
        item.addAlarm(EKAlarm(relativeOffset: -2 * 60 * 60))
        let controller = EKEventEditViewController()
        controller.eventStore = store
        controller.event = item
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let dismiss: DismissAction
        init(dismiss: DismissAction) { self.dismiss = dismiss }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            dismiss()
        }
    }
}

// MARK: - Eintragen: Daten prüfen

struct PruefenSheet: View {
    let event: Event
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var draft = MockData.profile

    /// Belegte und benötigte Plätze wie im Plugin (Summe aus Osnabrück und vor Ort).
    private var current: Int { event.osCount + event.cityCount }
    private var required: Int { event.needOS + event.needCity }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SheetHeader(title: "Bitte prüf deine Daten", subtitle: "Eintragen für \(event.city), \(Fmt.short.string(from: event.date))")
                    HintBox("Neues Semester: Bitte Adresse und Handynummer einmal bestätigen, dann geht es ohne diesen Schritt weiter.")
                    // Wie im Plugin (page.mybbsc.js): Hinweis, wenn schon alle Plätze belegt sind.
                    if required > 0 && current >= required {
                        HStack(alignment: .top, spacing: 10) {
                            Image("warnung").renderingMode(.template).resizable().scaledToFit().frame(width: 20, height: 20)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Dieses Event ist bereits voll").font(.system(size: 14, weight: .bold))
                                Text("Aktuell sind \(current) von \(required) Plätzen belegt. Du kannst dich trotzdem eintragen – wir melden uns, sobald wir die finale Auswahl getroffen haben.")
                                    .font(.system(size: 13))
                            }
                        }
                        .foregroundStyle(Theme.hintText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card(Theme.hintBg, border: Theme.hintLine, padding: 12)
                    }
                    HStack(spacing: 10) {
                        LabeledField(label: "Vorname", text: $draft.first)
                        LabeledField(label: "Nachname", text: $draft.last)
                    }
                    LabeledField(label: "Adresse", text: $draft.address)
                    HStack(spacing: 10) {
                        LabeledField(label: "PLZ", text: $draft.zip, keyboard: .numberPad)
                        LabeledField(label: "Wohnort", text: $draft.city)
                    }
                    LabeledField(label: "Handynummer", text: $draft.phone, keyboard: .phonePad)
                }
                .padding(20)
            }
            FooterBar {
                Button("Abbrechen") { dismiss() }.buttonStyle(SecondaryButtonStyle())
            } right: {
                Button {
                    store.save(draft)
                    store.register(event.id)
                    dismiss()
                } label: { Label("Daten korrekt, eintragen", systemImage: "checkmark") }
                    .buttonStyle(PrimaryButtonStyle())
            }
        }
        .foregroundStyle(Theme.ink)
        .onAppear { if let profile = store.profile { draft = profile } }
    }
}

// MARK: - Admin: Nachricht an Team

struct NachrichtView: View {
    let event: Event
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var message = ""
    @State private var whatsapp = true

    private var recipients: [Member] { event.members.filter { $0.id != store.myID } }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SheetHeader(title: "Nachricht an Team")
                    Text("Nur für Admins (WordPress-Rolle auf bierbachelor.com). Wird als Push an die App geschickt.")
                        .font(.system(size: 13)).foregroundStyle(Theme.muted).card(padding: 12)
                    SectionLabel("Empfänger")
                    Text("\(event.city) · \(Fmt.short.string(from: event.date)) · \(recipients.count) Personen").font(.system(size: 14))
                    FlowLayout { ForEach(recipients) { MemberPill(member: $0) } }
                    LabeledField(label: "Titel", text: $title)
                    LabeledArea(label: "Nachricht", text: $message, lines: 4)
                    ToggleRow(title: "Zusätzlich per WhatsApp senden", isOn: $whatsapp)
                }
                .padding(20)
            }
            FooterBar {
                Button("Abbrechen") { dismiss() }.buttonStyle(SecondaryButtonStyle())
            } right: {
                Button {
                    store.sendMessage(event.id, title: title, body: message, whatsapp: whatsapp)
                    dismiss()
                } label: { Label("Senden", systemImage: "paperplane") }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(title.isEmpty || message.isEmpty)
            }
        }
        .foregroundStyle(Theme.ink)
    }
}

// MARK: - Admin: Dispo bearbeiten

struct DispoView: View {
    let event: Event
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var dispo = Dispo(departure: "", cars: "", schedule: "", note: "")
    @State private var push = true
    @State private var email = true
    @State private var whatsapp = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SheetHeader(title: "Dispo bearbeiten", subtitle: "\(event.city) · \(Fmt.short.string(from: event.date)) · nur für Admins")
                    LabeledField(label: "Abfahrt Osnabrück", text: $dispo.departure, placeholder: "15:00", keyboard: .numbersAndPunctuation)
                    LabeledArea(label: "Autos und Fahrer", text: $dispo.cars, lines: 2)
                    LabeledArea(label: "Ablaufplan", text: $dispo.schedule, lines: 5)
                    LabeledArea(label: "Hinweise für Start oder Endlocation", text: $dispo.note, lines: 2)
                    SectionLabel("Team informieren")
                    ToggleRow(title: "Push", isOn: $push)
                    ToggleRow(title: "E-Mail", isOn: $email)
                    ToggleRow(title: "WhatsApp", isOn: $whatsapp)
                }
                .padding(20)
            }
            FooterBar {
                Button("Abbrechen") { dismiss() }.buttonStyle(SecondaryButtonStyle())
            } right: {
                Button("Speichern und informieren") {
                    store.saveDispo(event.id, dispo: dispo, push: push, email: email, whatsapp: whatsapp)
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .foregroundStyle(Theme.ink)
        .onAppear {
            dispo = Dispo(departure: event.departure,
                          cars: event.cars.joined(separator: "\n"),
                          schedule: event.schedule.map { $0.time + " " + $0.text }.joined(separator: "\n"),
                          note: event.scheduleNote)
        }
    }
}
