import SwiftUI

enum DetailTab: Int, CaseIterable, Identifiable {
    case uebersicht, leitfaden, team, orte, ablauf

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
    /// Diese Reiter sieht ein eingetragener Mitarbeiter erst, wenn der Leitfaden bestätigt ist.
    var needsGuide: Bool { self == .orte || self == .ablauf }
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
    @State private var confirmAssign = false
    @State private var guideHint = false
    @State private var assigning = false
    @State private var assignResult: String?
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
                        case .leitfaden: guide(event)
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

    /// Ob der Reiter für diesen Termin noch gesperrt ist.
    private func isLocked(_ item: DetailTab) -> Bool {
        guard item.needsGuide, let event = store.event(eventID) else { return false }
        return store.guideLocked(event)
    }

    private func select(_ item: DetailTab) {
        if isLocked(item) {
            guideHint = true
            tab = .leitfaden
        } else {
            tab = item
        }
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(DetailTab.allCases) { item in
                Button { select(item) } label: {
                    HStack(spacing: 3) {
                        if isLocked(item) {
                            Image(systemName: "lock.fill").font(.system(size: 9)).accessibilityLabel("Gesperrt")
                        }
                        Text(item.title)
                    }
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
                // Vom Leitfaden geht es erst weiter, wenn jeder Abschnitt bestätigt ist.
                let blocked = isLocked(next) || (tab == .leitfaden && (store.event(eventID).map { store.guideLocked($0) } ?? false))
                Button {
                    if blocked { guideHint = true; tab = .leitfaden } else { tab = next }
                } label: {
                    HStack(spacing: 4) {
                        if blocked { Image(systemName: "lock.fill").font(.system(size: 10)) }
                        Text(next.title)
                        Image(systemName: "chevron.right")
                    }
                }
                .opacity(blocked ? 0.45 : 1)
                .accessibilityLabel(blocked ? "Nächster Reiter gesperrt, bitte zuerst den Leitfaden bestätigen" : "Nächster Reiter: \(next.title)")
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
        if store.guideNag(event) {
            Button { tab = .leitfaden } label: {
                HintBox("📋 Leitfaden noch nicht bestätigt. Bitte jeden Abschnitt bestätigen, dann siehst du Orte & Fahrt und den Ablauf.")
            }
            .buttonStyle(.plain)
        }
        VStack(spacing: 8) {
            row("Abfahrt", Event.clock(event.departure))
            row("Aufbau", Event.clock(event.setupTime))
            ForEach(event.starts) { group in
                placeRow("Start", group.location.name, icon: "pin", note: "", time: Event.clock(group.time))
            }
            ForEach(event.ends) { location in
                placeRow("Endlocation", location.name, icon: "diplomhut", note: "Prüfung ab: ", time: event.endFrom.isEmpty ? "" : "\(event.endFrom) Uhr")
            }
            if event.ends.isEmpty {
                placeRow("Endlocation", "TBA", icon: "diplomhut", note: "Prüfung ab: ", time: event.endFrom.isEmpty ? "" : "\(event.endFrom) Uhr")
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
            section("🛌 Hotel") {
                Label { Text(hotel) } icon: {
                    Image("laden").renderingMode(.template).resizable().scaledToFit().frame(width: 16, height: 16)
                }
            }
        }

        section("⏰ Nach dem Event") {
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
        section("🚀 Team für \(event.city)") {
            FlowLayout {
                ForEach(event.members) { member in
                    MemberPill(member: member, isMe: member.id == store.myID) { contact = ContactRef(member: member, event: event) }
                }
            }
        }
        section("📲✏️ Zuordnung zu Aufgaben / Starts / Clubs (Ende)") {
            if store.isAdmin {
                Button {
                    confirmAssign = true
                } label: {
                    HStack(spacing: 8) {
                        if assigning { ProgressView() }
                        Text("Automatisch zuordnen").font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.fieldLine))
                }
                .buttonStyle(.plain)
                .disabled(assigning)
                .confirmationDialog("Team automatisch zuordnen?", isPresented: $confirmAssign, titleVisibility: .visible) {
                    Button("Zuordnen und speichern") {
                        assigning = true
                        Task {
                            assignResult = await store.autoAssign(event.id)
                            assigning = false
                        }
                    }
                    Button("Abbrechen", role: .cancel) {}
                } message: {
                    Text("Verantwortung, Fahrer samt Auto, Anreise am Vortag und Start-/Endlocation werden nach den Regeln aus Städte gesetzt. Bestehende Zuordnungen werden überschrieben.")
                }
                .alert("Automatisch zuordnen", isPresented: Binding(get: { assignResult != nil }, set: { if !$0 { assignResult = nil } })) {
                    Button("OK") { assignResult = nil }
                } message: {
                    Text(assignResult ?? "")
                }
            }
            if event.hasUnassigned {
                HintBox("Es sind noch nicht alle Mitarbeiter einer Aufgabe zugeordnet worden.")
            }
            // Erst die eigene Startlocation, dann die anderen (leicht ausgegraut). Am Start immer Zeugnisse, dazu Scannen, wenn in Städte eingestellt.
            let myStart = event.starts.contains { $0.memberIDs.contains(store.myID) }
            ForEach(event.starts.filter { $0.memberIDs.contains(store.myID) } + event.starts.filter { !$0.memberIDs.contains(store.myID) }) { group in
                teamBox(title: group.location.name, icon: "pin", team: event.startTeam(group), event: event,
                        dimmed: myStart && !group.memberIDs.contains(store.myID)) { member in
                    member.roles.contains(.scan) ? "Zeugnisse, Scannen" : "Zeugnisse"
                }
            }
            // Endlocations genauso. Die Aufgabe am Ende ist immer Prüfungen.
            let isMine: (Location) -> Bool = { location in event.endTeam(location).contains { $0.id == store.myID } }
            let myEnd = event.ends.contains(where: isMine)
            ForEach(event.ends.filter(isMine) + event.ends.filter { !isMine($0) }) { location in
                teamBox(title: location.name, icon: "diplomhut", team: event.endTeam(location), event: event,
                        dimmed: myEnd && !isMine(location)) { _ in "Prüfungen" }
            }
            RoleLegend()
        }
        Text("Tipp auf einen Namen zeigt Startort und Handynummer.").font(.system(size: 12)).foregroundStyle(Theme.muted)
    }

    // MARK: Orte & Fahrt

    @ViewBuilder
    private func places(_ event: Event) -> some View {
        section("📍 Adressen & Hinweise") {
            HintBox(Leitfaden.fixed.openingHint)
            ForEach(event.starts) { group in
                LocationCard(title: "Startlocation", icon: "pin", location: group.location)
            }
            ForEach(event.ends) { location in
                LocationCard(title: "Endlocation", icon: "diplomhut", location: location)
            }
            Text(Leitfaden.fixed.examHint).foregroundStyle(Theme.muted)
        }
        section("🚗 Abfahrt des Teams in Osnabrück") {
            bullets(Leitfaden.fixed.departure)
            if !event.cars.isEmpty { Text(Leitfaden.fixed.carsReady) }
            if !event.cars.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(event.cars, id: \.self) { car in
                        Label { Text(car) } icon: {
                            Image("auto").renderingMode(.template).resizable().scaledToFit().frame(width: 16, height: 16)
                        }
                    }
                }
                .card(.white)
            }
            bullets(Leitfaden.fixed.driving)
        }
    }

    // MARK: Ablauf

    @ViewBuilder
    private func schedule(_ event: Event) -> some View {
        section("🕒 Ablaufplan") {
            VStack(spacing: 0) {
                ForEach(event.schedule) { item in
                    HStack(alignment: .top, spacing: 12) {
                        Text(item.time).font(.system(size: 14, weight: .bold))
                            .frame(width: item.time.count > 5 ? 104 : 52, alignment: .leading)
                        Text(scheduleText(item.text))
                        Spacer(minLength: 8)
                        if !item.who.isEmpty {
                            Text(item.who).foregroundStyle(Theme.muted).multilineTextAlignment(.trailing)
                        }
                    }
                    .padding(.vertical, 10)
                    .overlay(alignment: .top) { Rectangle().fill(Color(hex: 0xECECF1)).frame(height: 1) }
                }
            }
            if !event.schedule.isEmpty {
                Text("*Abbau kann sich verzögern, damit verzögert / verringert sich auch die Pause")
                    .font(.system(size: 12)).foregroundStyle(Theme.muted)
            }
            if !event.scheduleNote.isEmpty {
                Text("Hinweise für Start oder Endlocation: " + event.scheduleNote).foregroundStyle(Theme.muted)
            }
        }
    }

    // MARK: Leitfaden

    @ViewBuilder
    private func guide(_ event: Event) -> some View {
        let accepted = store.guideAccepted(event.id)
        let open = Leitfaden.sections.filter { !accepted.contains($0.id) }.count

        if event.registered {
            if open > 0 {
                HintBox(guideHint
                        ? "🔒 Orte & Fahrt und Ablauf sind gesperrt, bis du jeden Abschnitt bestätigt hast. Noch offen: \(open) von \(Leitfaden.sections.count)."
                        : "📋 Bitte jeden Abschnitt lesen und bestätigen. Noch offen: \(open) von \(Leitfaden.sections.count).")
            } else {
                Text("✅ Leitfaden bestätigt.").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.button)
            }
        }

        ForEach(Leitfaden.sections) { part in
            section(part.title) {
                bullets(part.items)
                if event.registered {
                    ToggleRow(title: "Gelesen und akzeptiert", isOn: Binding(
                        get: { store.guideAccepted(event.id).contains(part.id) },
                        set: { store.setGuide(event.id, section: part.id, accepted: $0) }
                    ))
                }
            }
        }
        section("📚 How-Tos & Fotos von vorherigen Starts / Ende") {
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

    /// Eine Person mit ihrer Aufgabe: Pin = Startlocation, Diplomhut = Endlocation.
    private func taskRow(_ member: Member, task: String, icon: String, event: Event) -> some View {
        HStack(spacing: 8) {
            Image(icon).resizable().scaledToFit().frame(width: 16, height: 16).foregroundStyle(Theme.muted).accessibilityHidden(true)
            MemberPill(member: member, isMe: member.id == store.myID) { contact = ContactRef(member: member, event: event) }
            Text(task).font(.system(size: 13)).foregroundStyle(Theme.muted)
            Spacer(minLength: 0)
        }
    }

    /// Container einer Start- oder Endlocation mit ihren Personen und Aufgaben.
    private func teamBox(title: String, icon: String, team: [Member], event: Event, dimmed: Bool, task: @escaping (Member) -> String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(icon).resizable().scaledToFit().frame(width: 18, height: 18).accessibilityHidden(true)
                Text(title).font(.system(size: 14, weight: .semibold))
            }
            ForEach(team) { member in
                taskRow(member, task: task(member), icon: icon, event: event)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(.white)
        .opacity(dimmed ? 0.55 : 1)
    }

    /// Zeile der Übersicht: "Start: Name" bzw. "Endlocation: Name" (Name fett), rechts die Uhrzeit fett.
    private func placeRow(_ label: String, _ name: String, icon: String, note: String, time: String) -> some View {
        HStack(spacing: 8) {
            Image(icon).resizable().scaledToFit().frame(width: 18, height: 18).foregroundStyle(Theme.muted).accessibilityHidden(true)
            (Text(label + ": ").foregroundColor(Theme.muted) + Text(name).fontWeight(.semibold))
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            if !time.isEmpty {
                (Text(note).font(.system(size: 13)).foregroundColor(Theme.muted) + Text(time).font(.system(size: 15, weight: .semibold)))
                    .lineLimit(1).layoutPriority(1)
            }
        }
    }

    /// Bezeichnungen im Ablaufplan der App.
    private func scheduleText(_ text: String) -> String {
        switch text {
        case "Abfahrt": return "Abfahrt aus OS"
        case "Aufbau": return "Aufbau für den Start"
        default: return text
        }
    }

    private func row(_ label: String, _ value: String, icon: String? = nil) -> some View {
        HStack {
            if let icon {
                Image(icon).resizable().scaledToFit().frame(width: 18, height: 18).foregroundStyle(Theme.muted).accessibilityHidden(true)
            }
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
    var icon: String? = nil
    let location: Location
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                if let icon {
                    Image(icon).resizable().scaledToFit().frame(width: 16, height: 16).accessibilityHidden(true)
                }
                Text(title).font(.system(size: 12))
            }
            .foregroundStyle(Theme.muted)
            Text(location.name).font(.system(size: 15, weight: .semibold))
            Text(location.address)
            Text("Öffnungszeit: " + location.openingHours).foregroundStyle(Theme.muted)
            if !location.contactName.isEmpty {
                Text((location.contactRole ?? "Ansprechpartner") + ": " + location.contactName)
            }
            if !location.contactPhone.isEmpty {
                Text(location.contactPhone).fontWeight(.semibold)
            }

            HStack(spacing: 8) {
                Button { open(location.mapsURL) } label: { Label("Karte", systemImage: "mappin.and.ellipse").frame(maxWidth: .infinity) }
                    .buttonStyle(SmallButtonStyle())
                if !location.contactPhone.isEmpty {
                    Button { open(Contact.telURL(location.contactPhone)) } label: { Label("Anrufen", systemImage: "phone").frame(maxWidth: .infinity) }
                        .buttonStyle(SmallButtonStyle())
                    Button { open(Contact.whatsAppURL(location.contactPhone)) } label: { Label("WA", systemImage: "message").frame(maxWidth: .infinity) }
                        .buttonStyle(SmallButtonStyle(filled: true))
                }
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
    /// Nummer mit Ländervorwahl ohne Plus: "0171 …" wird zu "49171…", "0049…" und "+49…" zu "49…".
    static func international(_ phone: String) -> String {
        let all = digits(phone)
        if all.hasPrefix("00") { return String(all.dropFirst(2)) }
        if all.hasPrefix("0") { return "49" + all.dropFirst() }
        return all
    }
    static func telURL(_ phone: String) -> String { "tel:+" + international(phone) }
    static func whatsAppURL(_ phone: String) -> String { "https://wa.me/" + international(phone) }
}
