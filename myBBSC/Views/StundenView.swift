import SwiftUI

enum HoursMode: String, CaseIterable, Identifiable {
    case liste = "Liste", woche = "Woche", kalender = "Kalender"
    var id: String { rawValue }
}

struct StundenView: View {
    @EnvironmentObject var store: AppStore
    @State private var mode: HoursMode = .liste
    @State private var month = Date()
    @State private var weekStart = deCalendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
    @State private var editing: HourEntry?
    @State private var creating: HourEntry?
    @State private var showLock = false
    @State private var showTemplates = false

    private var entries: [HourEntry] { store.entries(in: month) }
    private var sum: Double { entries.reduce(0) { $0 + $1.total } }
    private var openCount: Int { entries.filter { $0.state == .offen }.count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let notice = store.notice { HintBox(notice) }
                Picker("Ansicht", selection: $mode) {
                    ForEach(HoursMode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                switch mode {
                case .liste: list
                case .woche: week
                case .kalender: calendar
                }
            }
            .padding(20)
        }
        .navigationTitle("Stunden")
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await store.loadAll() }
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { showTemplates = true } label: { Image(systemName: "doc.text") }
                    .accessibilityLabel("Vorlagen")
                Button { creating = store.newEntry(on: Date()) } label: { Image(systemName: "plus.circle.fill") }
                    .accessibilityLabel("Neuer Eintrag")
            }
        }
        .sheet(item: $editing) { EntryFormView(entry: $0, isNew: false) }
        .sheet(item: $creating) { EntryFormView(entry: $0, isNew: true) }
        .sheet(isPresented: $showLock) { LockSheet(month: month).presentationDetents([.medium]) }
        .sheet(isPresented: $showTemplates) { VorlagenView() }
    }

    // MARK: Navigation Monat / Woche

    private func stepper(_ title: String, back: @escaping () -> Void, forward: @escaping () -> Void) -> some View {
        HStack {
            Button(action: back) { Image(systemName: "chevron.left").frame(width: 36, height: 36) }
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityLabel("Zurück")
            Spacer()
            Text(title).font(.system(size: 16, weight: .semibold))
            Spacer()
            Button(action: forward) { Image(systemName: "chevron.right").frame(width: 36, height: 36) }
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityLabel("Weiter")
        }
    }

    private var monthStepper: some View {
        stepper(Fmt.month.string(from: month), back: { month = month.adding(months: -1) }, forward: { month = month.adding(months: 1) })
    }

    // MARK: Liste

    @ViewBuilder
    private var list: some View {
        monthStepper
        HStack(spacing: 8) {
            StatTile(label: "Stunden", value: Fmt.hours(sum))
            StatTile(label: "Limit", value: Fmt.hours(store.profile?.monthLimit ?? 0))
            StatTile(label: "Verdienst", value: Fmt.euro(sum * (store.profile?.hourlyRate ?? 0)))
        }
        ForEach(entries) { entry in
            Button { editing = entry } label: { EntryRow(entry: entry) }
                .buttonStyle(.plain)
        }
        if entries.isEmpty {
            Text("Keine Einträge in diesem Monat.").font(.system(size: 14)).foregroundStyle(Theme.muted)
        }
        if openCount > 0 {
            Button { showLock = true } label: { Label("Monat abschließen und sperren", systemImage: "lock") }
                .buttonStyle(SecondaryButtonStyle())
        }
    }

    // MARK: Woche

    @ViewBuilder
    private var week: some View {
        let days = (0..<7).map { weekStart.adding(days: $0) }
        let weekEntries = store.hours.filter { entry in days.contains { $0.sameDay(as: entry.date) } }
        stepper("KW \(deCalendar.component(.weekOfYear, from: weekStart)) · \(Fmt.day.string(from: weekStart)) – \(Fmt.day.string(from: weekStart.adding(days: 6)))",
                back: { weekStart = weekStart.adding(days: -7) }, forward: { weekStart = weekStart.adding(days: 7) })
        ForEach(days, id: \.self) { day in
            let entry = weekEntries.first { $0.date.sameDay(as: day) }
            Button {
                if let entry { editing = entry } else { creating = store.newEntry(on: day) }
            } label: {
                HStack {
                    Text(Fmt.weekdayShort.string(from: day)).font(.system(size: 14, weight: .semibold))
                    if let entry {
                        Text("\(entry.start) – \(entry.end) · \(entry.place)").font(.system(size: 12)).foregroundStyle(Theme.muted)
                    } else {
                        Text("Kein Eintrag").font(.system(size: 12)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(entry.map { Fmt.hours($0.total) } ?? "–")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(entry == nil ? Theme.muted : Theme.button)
                }
                .card(.white)
            }
            .buttonStyle(.plain)
        }
        HStack {
            Text("Summe Woche").font(.system(size: 15, weight: .semibold))
            Spacer()
            Text(Fmt.hours(weekEntries.reduce(0) { $0 + $1.total })).font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.button)
        }
        .card()
    }

    // MARK: Kalender

    @ViewBuilder
    private var calendar: some View {
        let range = deCalendar.range(of: .day, in: .month, for: month) ?? 1..<31
        let first = deCalendar.date(from: deCalendar.dateComponents([.year, .month], from: month)) ?? month
        let offset = (deCalendar.component(.weekday, from: first) + 5) % 7
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

        monthStepper
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"], id: \.self) { name in
                Text(name).font(.system(size: 11, weight: .semibold)).foregroundStyle(Theme.muted)
            }
            ForEach(0..<offset, id: \.self) { _ in Color.clear.frame(height: 46) }
            ForEach(Array(range), id: \.self) { day in
                let date = first.adding(days: day - 1)
                let entry = entries.first { $0.date.sameDay(as: date) }
                Button {
                    if let entry { editing = entry } else { creating = store.newEntry(on: date) }
                } label: {
                    VStack(spacing: 1) {
                        Text("\(day)").font(.system(size: 14, weight: entry == nil ? .regular : .bold))
                        if let entry {
                            Text(Fmt.hours(entry.total)).font(.system(size: 9, weight: .semibold)).foregroundStyle(entry.state.color)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(entry == nil ? Color.white : Theme.surface, in: RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.line))
                }
                .buttonStyle(.plain)
            }
        }
        HStack(spacing: 12) {
            ForEach([EntryState.offen, .bestaetigt, .rueckfrage, .abgelehnt], id: \.self) { state in
                HStack(spacing: 4) {
                    Circle().fill(state.color).frame(width: 7, height: 7)
                    Text(state.label)
                }
            }
        }
        .font(.system(size: 12))
        HStack(spacing: 8) {
            StatTile(label: "Stunden", value: Fmt.hours(sum))
            StatTile(label: "Einträge", value: "\(entries.count)")
            StatTile(label: "Offen", value: "\(openCount)")
        }
    }
}

/// Einzeilige Zeile: Datum, Ort und Aufgabe, Zeit, Stunden, Status rechts.
struct EntryRow: View {
    let entry: HourEntry

    var body: some View {
        HStack(spacing: 10) {
            Text(Fmt.day.string(from: entry.date)).font(.system(size: 15, weight: .bold)).frame(width: 52, alignment: .leading)
            Text("\(entry.place) · \(entry.task)").font(.system(size: 14, weight: .semibold)).lineLimit(1)
            Spacer(minLength: 4)
            Text(Fmt.hours(entry.total)).font(.system(size: 15, weight: .bold))
            StateBadge(text: entry.state.label, color: entry.state.color)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 52)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2).fill(entry.state.color).frame(width: 3).padding(.vertical, 8)
        }
        .foregroundStyle(Theme.ink)
    }
}

// MARK: - Eintrag erfassen / bearbeiten

struct EntryFormView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State var entry: HourEntry
    let isNew: Bool

    /// Geplante Zeit aus dem Termin am selben Tag im selben Ort
    private var planned: Event? {
        store.events.first { $0.date.sameDay(as: entry.date) && $0.city == entry.place }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SheetHeader(title: isNew ? "Neuer Eintrag" : "Eintrag bearbeiten")

                    if let hint = entry.hint, entry.state == .rueckfrage {
                        VStack(alignment: .leading, spacing: 4) {
                            StateBadge(text: "Rückfrage", color: EntryState.rueckfrage.color)
                            Text(hint).font(.system(size: 13)).foregroundStyle(Theme.hintText)
                        }
                        .card(Theme.hintBg, border: Theme.hintLine, padding: 12)
                    }
                    if !entry.state.editable {
                        HintBox("Dieser Eintrag ist \(entry.state.label.lowercased()) und kann nicht mehr geändert werden.")
                    }

                    DatePicker("Datum", selection: $entry.date, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "de_DE"))
                        .font(.system(size: 15, weight: .semibold))
                    HStack(spacing: 10) {
                        LabeledField(label: "Start (ohne Reisezeit)", text: $entry.start, placeholder: "18:00", keyboard: .numbersAndPunctuation)
                        LabeledField(label: "Ende (ohne Reisezeit)", text: $entry.end, placeholder: "23:30", keyboard: .numbersAndPunctuation)
                    }
                    HStack(spacing: 10) {
                        NumberField(label: "Pause (Std.)", value: $entry.pause)
                        NumberField(label: "Reisezeit (Std.)", value: $entry.travel)
                    }
                    ToggleRow(title: "Fahrer (volle Fahrzeit)", icon: "car", isOn: $entry.driver)
                    HStack(spacing: 10) {
                        MenuField(label: "Arbeitsort", selection: $entry.place, options: store.places)
                        MenuField(label: "Aufgabe", selection: $entry.task, options: store.tasks)
                    }

                    if let planned {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Geplante Zeit für \(planned.city), \(Fmt.day.string(from: planned.date))").font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.button)
                                Text("\(planned.starts.first?.time ?? planned.departure) – \(planned.endFrom)").font(.system(size: 13))
                            }
                            Spacer()
                            Button("Übernehmen") {
                                entry.start = planned.starts.first?.time ?? planned.departure
                                entry.end = planned.endFrom
                            }
                            .font(.system(size: 13, weight: .semibold))
                        }
                        .card(Theme.brand.opacity(0.08), border: Theme.brand.opacity(0.3), padding: 12)
                    }

                    LabeledArea(label: "Beschreibung", text: $entry.note, placeholder: "Beschreibung", lines: 2)

                    HStack {
                        Text("AZ \(Fmt.hours(entry.work)) Std. · Gesamt inkl. Reise").font(.system(size: 14)).foregroundStyle(Theme.muted)
                        Spacer()
                        Text("\(Fmt.hours(entry.total)) Std.").font(.system(size: 15, weight: .bold))
                    }
                    .card(padding: 12)
                }
                .padding(20)
                .disabled(!entry.state.editable)
            }
            FooterBar {
                Button("Abbrechen") { dismiss() }.buttonStyle(SecondaryButtonStyle())
            } right: {
                Button(entry.state == .rueckfrage ? "Speichern und sperren" : "Speichern") {
                    var saved = entry
                    if saved.state == .rueckfrage { saved.state = .gesperrt }
                    store.save(saved)
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(!entry.state.editable || minutes(entry.start) == nil || minutes(entry.end) == nil)
            }
        }
        .foregroundStyle(Theme.ink)
    }
}

struct NumberField: View {
    let label: String
    @Binding var value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(hex: 0x4A4D57))
            TextField("0,00", value: $value, format: .number.precision(.fractionLength(2)))
                .keyboardType(.decimalPad)
                .font(.system(size: 16))
                .padding(.horizontal, 12)
                .frame(minHeight: 46)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.fieldLine))
        }
    }
}

struct MenuField: View {
    let label: String
    @Binding var selection: String
    let options: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color(hex: 0x4A4D57))
            Menu {
                Picker(label, selection: $selection) {
                    ForEach(options, id: \.self) { Text($0).tag($0) }
                }
            } label: {
                HStack {
                    Text(selection.isEmpty ? (options.isEmpty ? "Keine Auswahl geladen" : "Bitte wählen") : selection)
                        .font(.system(size: 16)).foregroundStyle(selection.isEmpty ? Theme.muted : Theme.ink).lineLimit(1)
                    Spacer()
                    Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 46)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.fieldLine))
            }
            .disabled(options.isEmpty)
        }
    }
}

// MARK: - Monat sperren

struct LockSheet: View {
    let month: Date
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let entries = store.entries(in: month)
        let open = entries.filter { $0.state == .offen }.count
        let sum = entries.reduce(0) { $0 + $1.total }

        VStack(alignment: .leading, spacing: 14) {
            SheetHeader(title: "\(Fmt.month.string(from: month)) abschließen?")
            Text("Alle \(open) offenen Einträge werden gesperrt und an die Abrechnung übergeben. Danach kannst du sie nur noch ändern, wenn sie mit Rückfrage zurückkommen.")
                .font(.system(size: 14))
            VStack(spacing: 6) {
                line("Einträge", "\(entries.count)")
                line("Stunden gesamt", Fmt.hours(sum))
                line("Verdienst", Fmt.euro(sum * (store.profile?.hourlyRate ?? 0)))
            }
            .card(padding: 12)
            HStack(spacing: 10) {
                Button("Abbrechen") { dismiss() }.buttonStyle(SecondaryButtonStyle())
                Button {
                    store.lock(month: month)
                    dismiss()
                } label: { Label("Monat sperren", systemImage: "lock") }
                    .buttonStyle(PrimaryButtonStyle())
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .foregroundStyle(Theme.ink)
    }

    private func line(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).fontWeight(.semibold)
        }
        .font(.system(size: 14))
    }
}

// MARK: - Vorlagen

struct VorlagenView: View {
    @EnvironmentObject var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var date = makeDate(2027, 1, 16)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                SheetHeader(title: "Vorlagen")
                Text("Eine Vorlage legt mehrere Einträge auf einmal an, z. B. den Zweitages-Eintrag für eine Event-Nacht (Tag 1 bis 24:00, Tag 2 ab 00:00).")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
                DatePicker("Anwenden auf", selection: $date, displayedComponents: .date)
                    .environment(\.locale, Locale(identifier: "de_DE"))
                    .font(.system(size: 15, weight: .semibold))

                ForEach($store.templates) { $template in
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle(isOn: $template.active) {
                            Text(template.name).font(.system(size: 15, weight: .semibold))
                        }
                        .toggleStyle(BrandToggleStyle())
                        ForEach(Array(template.lines.enumerated()), id: \.offset) { index, line in
                            HStack {
                                Text("Tag \(index + 1) · \(line.start)–\(line.end) · \(line.task)").font(.system(size: 12)).foregroundStyle(Theme.muted)
                                Spacer()
                                Text(Fmt.hours(hours(line))).font(.system(size: 12, weight: .semibold))
                            }
                        }
                        HStack {
                            Spacer()
                            Button("Anwenden") {
                                store.apply(template, on: date)
                                dismiss()
                            }
                            .buttonStyle(SmallButtonStyle(filled: true))
                            .disabled(!template.active)
                            .opacity(template.active ? 1 : 0.4)
                        }
                    }
                    .card(.white)
                }
            }
            .padding(20)
        }
        .foregroundStyle(Theme.ink)
    }

    private func hours(_ line: TemplateLine) -> Double {
        guard let from = minutes(line.start), var to = minutes(line.end) else { return 0 }
        if to <= from { to += 24 * 60 }
        return max(0, Double(to - from) / 60 - line.pause)
    }
}
