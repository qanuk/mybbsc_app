import SwiftUI

enum DetailTab: Int, CaseIterable, Identifiable {
    case uebersicht, team, orte, ablauf, leitfaden

    var id: Int { rawValue }
    var title: String {
        switch self {
        case .uebersicht: return "Übersicht"
        case .team: return "Team"
        case .orte: return "Orte & Fahrt"
        case .ablauf: return "Ablauf"
        case .leitfaden: return "Leitfaden"
        }
    }
    var previous: DetailTab? { DetailTab(rawValue: rawValue - 1) }
    var next: DetailTab? { DetailTab(rawValue: rawValue + 1) }
}

/// Termin mit fünf Reitern. Inhalt entspricht der bisherigen Dispo-Mail.
struct TerminDetailView: View {
    let eventID: Int
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var tab: DetailTab = .uebersicht
    @State private var contact: ContactRef?
    @State private var showExport = false
    @State private var showJoin = false
    @State private var showDispo = false
    @State private var showMessage = false
    @State private var newEntry: HourEntry?

    var body: some View {
        if let event = store.event(eventID) {
            VStack(spacing: 0) {
                header(event)
                tabBar
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        switch tab {
                        case .uebersicht: overview(event)
                        case .team: team(event)
                        case .orte: places(event)
                        case .ablauf: schedule(event)
                        case .leitfaden: guide
                        }
                    }
                    .font(.system(size: 14))
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                arrows
                FooterBar {
                    Button("Kalender") { showExport = true }.buttonStyle(SecondaryButtonStyle())
                } right: {
                    if event.registered {
                        JoinedMark()
                    } else {
                        Button("Eintragen") { showJoin = true }.buttonStyle(PrimaryButtonStyle())
                    }
                }
            }
            .foregroundStyle(Theme.ink)
            .background(Color.white)
            .sheet(item: $contact) { KontaktSheet(ref: $0).presentationDetents([.medium]) }
            .sheet(isPresented: $showExport) { ExportSheet(event: event).presentationDetents([.medium]) }
            .sheet(isPresented: $showJoin) { PruefenSheet(event: event) }
            .sheet(isPresented: $showDispo) { DispoView(event: event) }
            .sheet(isPresented: $showMessage) { NachrichtView(event: event) }
            .sheet(item: $newEntry) { EntryFormView(entry: $0, isNew: true) }
        } else {
            Text("Termin nicht gefunden.").padding()
        }
    }

    // MARK: Kopf, Reiter, Pfeile

    private func header(_ event: Event) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(event.city).font(.system(size: 26, weight: .bold))
                Label { Text(event.type.title) } icon: { TypeIcon(type: event.type, size: 15) }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.button)
                Text(Fmt.full.string(from: event.date)).font(.system(size: 14)).foregroundStyle(Color(hex: 0x4A4D57))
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
        .padding(.horizontal, 20)
        .padding(.top, 24)
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(DetailTab.allCases) { item in
                Button { tab = item } label: {
                    Text(item.title)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .fixedSize()
                        .foregroundStyle(tab == item ? Theme.button : Theme.muted)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .overlay(alignment: .bottom) {
                            Rectangle().fill(tab == item ? Theme.brand : Color.clear).frame(height: 2)
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .overlay(alignment: .bottom) { Rectangle().fill(Color(hex: 0xECECF1)).frame(height: 1) }
    }

    /// Pfeile zum vorherigen und nächsten Reiter, über Kalender / Eintragen.
    private var arrows: some View {
        HStack {
            if let previous = tab.previous {
                Button { tab = previous } label: { Label(previous.title, systemImage: "chevron.left") }
                    .accessibilityLabel("Vorheriger Reiter: \(previous.title)")
            }
            Spacer()
            if let next = tab.next {
                Button { tab = next } label: {
                    HStack(spacing: 4) { Text(next.title); Image(systemName: "chevron.right") }
                }
                .accessibilityLabel("Nächster Reiter: \(next.title)")
            }
        }
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(Theme.button)
        .padding(.horizontal, 20)
        .frame(minHeight: 44)
        .overlay(alignment: .top) { Rectangle().fill(Color(hex: 0xECECF1)).frame(height: 1) }
    }

    // MARK: Übersicht

    @ViewBuilder
    private func overview(_ event: Event) -> some View {
        VStack(spacing: 8) {
            ForEach(Array(event.starts.enumerated()), id: \.element.id) { index, group in
                row("Start \(index + 1)", group.time.isEmpty ? "TBA" : "\(group.time) Uhr")
            }
            ForEach(Array(event.ends.enumerated()), id: \.element.id) { index, location in
                row(event.ends.count > 1 ? "Endlocation \(index + 1)" : "Endlocation", location.name)
            }
            if !event.endFrom.isEmpty || !event.endTo.isEmpty {
                row("Ende", [event.endFrom, event.endTo].filter { !$0.isEmpty }.joined(separator: " – ") + " Uhr")
            }
            HStack {
                Text("Team").foregroundStyle(Theme.muted)
                Spacer()
                QuotaPills(event: event)
            }
        }
        .card()

        if let updated = event.dispoUpdated {
            VStack(alignment: .leading, spacing: 6) {
                Text("Dispo aktualisiert").font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.button)
                Text(updated + (event.dispoChanges.map { " · geändert: " + $0 } ?? ""))
                if store.isAdmin {
                    Button("Dispo bearbeiten (Admin)") { showDispo = true }.buttonStyle(SmallButtonStyle())
                }
            }
            .card(Theme.brand.opacity(0.08), border: Theme.brand.opacity(0.3))
        } else if store.isAdmin {
            Button("Dispo bearbeiten (Admin)") { showDispo = true }.buttonStyle(SmallButtonStyle())
        }

        // Hotel nur, wenn wirklich gebucht
        if let hotel = event.hotel {
            section("Hotel (gebucht)") { Text(hotel) }
        }

        section("Nach dem Event") {
            Text("Stunden im System eintragen (gilt für alle, die Systemzugang haben).")
            Button {
                var entry = store.newEntry(on: event.date)
                entry.place = event.city
                newEntry = entry
            } label: { Label("Stunden eintragen", systemImage: "clock") }
                .buttonStyle(SmallButtonStyle(filled: true))
        }

        if store.isAdmin {
            Button { showMessage = true } label: { Label("Nachricht an Team (Admin)", systemImage: "paperplane") }
                .buttonStyle(SmallButtonStyle())
        }
    }

    // MARK: Team

    @ViewBuilder
    private func team(_ event: Event) -> some View {
        section("Team für \(event.city)") {
            FlowLayout {
                ForEach(event.members) { member in
                    MemberPill(member: member, isMe: member.id == store.myID) { contact = ContactRef(member: member, event: event) }
                }
            }
        }
        section("Zuordnung zu Aufgaben / Starts / Clubs (Ende)") {
            ForEach(event.starts) { group in
                VStack(alignment: .leading, spacing: 8) {
                    Text(event.routeText(group)).font(.system(size: 14, weight: .semibold))
                    FlowLayout {
                        ForEach(group.memberIDs.compactMap { event.member($0) }) { member in
                            MemberPill(member: member, isMe: member.id == store.myID) { contact = ContactRef(member: member, event: event) }
                        }
                    }
                }
                .card(.white)
            }
            RoleLegend()
        }
        Text("Tipp auf einen Namen zeigt Startort und Handynummer.").font(.system(size: 12)).foregroundStyle(Theme.muted)
    }

    // MARK: Orte & Fahrt

    @ViewBuilder
    private func places(_ event: Event) -> some View {
        section("Adressen & Hinweise") {
            HintBox(Leitfaden.fixed.openingHint)
            ForEach(Array(event.starts.enumerated()), id: \.element.id) { index, group in
                LocationCard(title: "Start \(index + 1)", location: group.location)
            }
            ForEach(Array(event.ends.enumerated()), id: \.element.id) { index, location in
                LocationCard(title: event.ends.count > 1 ? "Ende \(index + 1)" : "Ende", location: location)
            }
            Text(Leitfaden.fixed.examHint).foregroundStyle(Theme.muted)
        }
        section("Abfahrt des Teams in Osnabrück") {
            bullets(Leitfaden.fixed.departure)
            if !event.cars.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(event.cars, id: \.self) { car in Label(car, systemImage: "car") }
                }
                .card(.white)
            }
            bullets(Leitfaden.fixed.driving)
        }
    }

    // MARK: Ablauf

    @ViewBuilder
    private func schedule(_ event: Event) -> some View {
        section("Ablaufplan") {
            VStack(spacing: 0) {
                ForEach(event.schedule) { item in
                    HStack(alignment: .top, spacing: 12) {
                        Text(item.time).font(.system(size: 14, weight: .bold))
                            .frame(width: item.time.count > 5 ? 104 : 52, alignment: .leading)
                        Text(item.text)
                        Spacer(minLength: 8)
                        if !item.who.isEmpty {
                            Text(item.who).foregroundStyle(Theme.muted).multilineTextAlignment(.trailing)
                        }
                    }
                    .padding(.vertical, 10)
                    .overlay(alignment: .top) { Rectangle().fill(Color(hex: 0xECECF1)).frame(height: 1) }
                }
            }
            if event.schedule.isEmpty {
                Text("Der Ablaufplan liegt noch nicht vor.").foregroundStyle(Theme.muted)
            }
            if !event.scheduleNote.isEmpty {
                Text("Hinweise für Start oder Endlocation: " + event.scheduleNote).foregroundStyle(Theme.muted)
            }
        }
        section("Abschlüsse & Dauer") {
            bullets(Leitfaden.fixed.degrees)
            HintBox(Leitfaden.fixed.endHint)
        }
    }

    // MARK: Leitfaden

    @ViewBuilder
    private var guide: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Leitfaden.lead.title).font(.system(size: 15, weight: .bold))
            Text(Leitfaden.lead.text)
        }
        .card(Theme.brand.opacity(0.08), border: Theme.brand.opacity(0.3))

        ForEach(Leitfaden.sections, id: \.title) { part in
            section(part.title) { bullets(part.items) }
        }
        section("How-Tos & Fotos") {
            ForEach(Leitfaden.howTos, id: \.title) { item in
                Button {
                    if let url = URL(string: item.url) { openURL(url) }
                } label: {
                    HStack {
                        Text(item.title).font(.system(size: 14, weight: .semibold))
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(Theme.muted)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: Bausteine

    private func row(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).font(.system(size: 15, weight: .semibold))
        }
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(title)
            content()
        }
    }

    private func bullets(_ items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                    Text(item)
                }
            }
        }
    }
}

/// Location mit Adresse, Ansprechpartner und Parken (nur wenn in Städte gepflegt).
struct LocationCard: View {
    let title: String
    let location: Location
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.system(size: 12)).foregroundStyle(Theme.muted)
            Text(location.name).font(.system(size: 15, weight: .semibold))
            Text(location.address)
            Text("Öffnungszeit: " + location.openingHours).foregroundStyle(Theme.muted)
            Text("Ansprechpartner: " + location.contactName)
            Text(location.contactPhone).fontWeight(.semibold)

            HStack(spacing: 8) {
                Button { open(location.mapsURL) } label: { Label("Karte", systemImage: "mappin.and.ellipse").frame(maxWidth: .infinity) }
                    .buttonStyle(SmallButtonStyle())
                Button { open(Contact.telURL(location.contactPhone)) } label: { Label("Anrufen", systemImage: "phone").frame(maxWidth: .infinity) }
                    .buttonStyle(SmallButtonStyle())
                Button { open(Contact.whatsAppURL(location.contactPhone)) } label: { Label("WhatsApp", systemImage: "message").frame(maxWidth: .infinity) }
                    .buttonStyle(SmallButtonStyle(filled: true))
            }
            .padding(.top, 4)

            if let parking = location.parking {
                HStack(spacing: 10) {
                    Text("P")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 28, height: 28)
                        .background(Theme.button, in: RoundedRectangle(cornerRadius: 8))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Parken").font(.system(size: 12)).foregroundStyle(Theme.muted)
                        Text(parking.hint)
                    }
                    Spacer(minLength: 0)
                    if let maps = parking.mapsURL, !maps.isEmpty {
                        Button { open(maps) } label: { Label("Karte", systemImage: "mappin.and.ellipse") }
                            .buttonStyle(SmallButtonStyle())
                            .accessibilityLabel("Parkplatz in Google Maps öffnen")
                    }
                }
                .padding(10)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
                .padding(.top, 6)
            }
        }
        .card(.white)
    }

    private func open(_ string: String?) {
        if let string, let url = URL(string: string) { openURL(url) }
    }
}

enum Contact {
    static func digits(_ phone: String) -> String { phone.filter { $0.isNumber } }
    static func telURL(_ phone: String) -> String { "tel:+" + digits(phone) }
    static func whatsAppURL(_ phone: String) -> String { "https://wa.me/" + digits(phone) }
}
