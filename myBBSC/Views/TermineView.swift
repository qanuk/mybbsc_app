import SwiftUI

struct ContactRef: Identifiable {
    let member: Member
    let event: Event
    var id: String { "\(event.id)-\(member.id)" }
}

struct TermineView: View {
    @EnvironmentObject var store: AppStore
    @State private var onlyMine = false
    @State private var city = "Alle Städte"
    @State private var openID: Int?
    @State private var detail: Event?
    @State private var contact: ContactRef?
    @State private var export: Event?
    @State private var join: Event?

    private var cities: [String] { ["Alle Städte"] + Array(Set(store.events.map(\.city))).sorted() }
    private var filtered: [Event] {
        store.events
            .filter { (!onlyMine || $0.registered) && (city == "Alle Städte" || $0.city == city) }
            .sorted { $0.date < $1.date }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if let notice = store.notice { HintBox(notice) }
                if store.guideNagCount > 0 {
                    HintBox("📋 Leitfaden noch nicht bestätigt: " + store.events.filter { store.guideNag($0) }.map(\.city).joined(separator: ", ") + ". Bitte im Termin unter Leitfaden jeden Abschnitt bestätigen.")
                }
                HStack(spacing: 8) {
                    filterButton("Alle", active: !onlyMine) { onlyMine = false }
                    filterButton("Meine", active: onlyMine) { onlyMine = true }
                    Menu {
                        Picker("Stadt", selection: $city) {
                            ForEach(cities, id: \.self) { Text($0).tag($0) }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(city).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                            Image(systemName: "chevron.up.chevron.down").font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(Theme.ink)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.fieldLine))
                }

                ForEach(Array(filtered.enumerated()), id: \.element.id) { index, event in
                    if index == 0 || !filtered[index - 1].date.sameMonth(as: event.date) {
                        SectionLabel(Fmt.month.string(from: event.date)).padding(.top, 6)
                    }
                    if index == 0 || !filtered[index - 1].date.sameWeek(as: event.date) {
                        Text("KW \(event.date.isoWeek)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.button)
                    }
                    EventCard(event: event,
                              myID: store.myID,
                              isOpen: openID == event.id,
                              onToggle: { withAnimation(.easeInOut(duration: 0.2)) { openID = openID == event.id ? nil : event.id } },
                              onContact: { contact = ContactRef(member: $0, event: event) },
                              onExport: { export = event },
                              onDetail: { detail = event },
                              onJoin: { join = event })
                }

                if filtered.isEmpty {
                    Text("Keine Termine für diese Auswahl.").font(.system(size: 14)).foregroundStyle(Theme.muted).padding(.top, 20)
                }
            }
            .padding(20)
        }
        .navigationTitle("Termine")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await store.loadAll() }
        .onAppear { if openID == nil { openID = filtered.first?.id } }
        .sheet(item: $detail) { TerminDetailView(eventID: $0.id) }
        .sheet(item: $contact) { KontaktSheet(ref: $0).presentationDetents([.medium]) }
        .sheet(item: $export) { ExportSheet(event: $0).presentationDetents([.medium]) }
        .sheet(item: $join) { PruefenSheet(event: $0) }
    }

    private func filterButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(active ? Color.white : Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(active ? Theme.button : Color(hex: 0xF0F1F6), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}

/// Bier Bachelor zeigt das Bierglas aus dem WordPress-Backend (Dashicon "beer"), Cocktail Bachelor das Glas-Symbol.
struct TypeIcon: View {
    let type: EventType
    var size: CGFloat = 14

    var body: some View {
        if type == .bbsc {
            Image("bierglas").renderingMode(.template).resizable().scaledToFit().frame(width: size, height: size)
        } else {
            Image(systemName: type.icon)
        }
    }
}

struct TypeChip: View {
    let type: EventType

    var body: some View {
        TypeIcon(type: type, size: 14)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(type.color, in: RoundedRectangle(cornerRadius: 6))
            .accessibilityLabel(type.title)
    }
}

struct EventCard: View {
    let event: Event
    let myID: Int
    let isOpen: Bool
    var onToggle: () -> Void
    var onContact: (Member) -> Void
    var onExport: () -> Void
    var onDetail: () -> Void
    var onJoin: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onToggle) {
                HStack(spacing: 12) {
                    VStack(spacing: 0) {
                        Text(Fmt.weekday.string(from: event.date)).font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
                        Text(Fmt.day.string(from: event.date)).font(.system(size: 16, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 4)
                    .frame(width: 66, height: 52)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))

                    VStack(alignment: .leading, spacing: 5) {
                        Text(event.city).font(.system(size: 16, weight: .semibold))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 6) {
                            TypeChip(type: event.type)
                            Text("\(event.departure) Uhr Abfahrt").font(.system(size: 12)).foregroundStyle(Theme.muted)
                            if event.registered { StateBadge(text: "Dabei", color: Theme.joinedText) }
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                }
                .padding(12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(isOpen ? "Zuklappen" : "Aufklappen")

            if isOpen { details }
        }
        .foregroundStyle(Theme.ink)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(event.registered ? Theme.joined : Theme.line))
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text("Abfahrt:").foregroundStyle(Theme.muted).frame(width: 100, alignment: .leading)
                    Text(Event.clock(event.departure))
                }
                HStack(spacing: 8) {
                    Text("Aufbau:").foregroundStyle(Theme.muted).frame(width: 100, alignment: .leading)
                    Text(Event.clock(event.setupTime))
                }
                HStack(spacing: 8) {
                    Text("1. Startzeit:").foregroundStyle(Theme.muted).frame(width: 100, alignment: .leading)
                    Text(Event.clock(event.firstStartTime))
                }
                HStack(spacing: 8) {
                    Text("Team:").foregroundStyle(Theme.muted).frame(width: 100, alignment: .leading)
                    QuotaPills(event: event)
                }
            }
            .font(.system(size: 13))
            .card(.white, border: .clear, padding: 12)

            if !event.members.isEmpty {
                FlowLayout {
                    ForEach(event.members) { member in
                        MemberPill(member: member, isMe: member.id == myID) { onContact(member) }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(event.starts) { group in
                    VStack(alignment: .leading, spacing: 4) {
                        event.routeLabel(group).font(.system(size: 13, weight: .semibold))
                        let team = group.memberIDs.compactMap { event.member($0) }
                        if !team.isEmpty {
                            FlowLayout {
                                ForEach(team) { member in
                                    MemberPill(member: member, isMe: member.id == myID) { onContact(member) }
                                }
                            }
                        }
                    }
                }
                RoleLegend()
            }
            .card(.white, border: .clear, padding: 12)

            HStack(spacing: 8) {
                Button(action: onExport) { Label("Kalender", systemImage: "calendar.badge.plus") }
                    .buttonStyle(SmallButtonStyle())
                Button(action: onDetail) { Label("Details", systemImage: "eye") }
                    .buttonStyle(SmallButtonStyle())
                if event.registered {
                    JoinedMark(height: 40, fontSize: 13)
                } else {
                    Button("Eintragen", action: onJoin).buttonStyle(PrimaryButtonStyle(height: 40))
                }
            }
        }
        .padding([.horizontal, .bottom], 12)
    }
}

struct QuotaPills: View {
    let event: Event

    var body: some View {
        HStack(spacing: 6) {
            CountPill(text: event.quotaOS, background: Theme.osPill).accessibilityLabel("Osnabrück \(event.quotaOS)")
            CountPill(text: event.quotaCity, background: Theme.orange).accessibilityLabel("Vor Ort \(event.quotaCity)")
            CountPill(text: event.quotaTotal, background: Theme.greyPill, foreground: Theme.greyPillText).accessibilityLabel("Gesamt \(event.quotaTotal)")
        }
    }
}

/// "Dabei" ist eine Anzeige und kein Knopf: Austragen gibt es nicht.
struct JoinedMark: View {
    var height: CGFloat = 50
    var fontSize: CGFloat = 15

    var body: some View {
        Label("Dabei", systemImage: "checkmark")
            .font(.system(size: fontSize, weight: .semibold))
            .foregroundStyle(Theme.joinedText)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(Theme.joined.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
    }
}
