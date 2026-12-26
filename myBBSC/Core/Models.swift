import SwiftUI

// MARK: - Helfer

enum Fmt {
    static func make(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "de_DE")
        formatter.dateFormat = format
        return formatter
    }
    static let day = make("dd.MM.")
    static let short = make("dd.MM.yyyy")
    static let full = make("EEEE, dd.MM.yyyy")
    static let weekday = make("EEEEEE")
    static let weekdayShort = make("EEEEEE, dd.MM.yyyy")
    static let month = make("LLLL yyyy")

    /// 7.0 -> "7,00"
    static func hours(_ value: Double) -> String {
        String(format: "%.2f", value).replacingOccurrences(of: ".", with: ",")
    }
    static func euro(_ value: Double) -> String { hours(value) + " €" }
}

var deCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = Locale(identifier: "de_DE")
    calendar.firstWeekday = 2
    return calendar
}()

func makeDate(_ year: Int, _ month: Int, _ day: Int) -> Date {
    deCalendar.date(from: DateComponents(year: year, month: month, day: day)) ?? Date()
}

extension Date {
    /// Datum mit Uhrzeit "HH:mm".
    func at(_ time: String) -> Date {
        let parts = time.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return self }
        return deCalendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: self) ?? self
    }
    /// Kalenderwoche nach ISO 8601 (Montag bis Sonntag), wie in Deutschland üblich.
    var isoWeek: Int { Calendar(identifier: .iso8601).component(.weekOfYear, from: self) }
    func sameWeek(as other: Date) -> Bool { Calendar(identifier: .iso8601).isDate(self, equalTo: other, toGranularity: .weekOfYear) }
    func sameMonth(as other: Date) -> Bool { deCalendar.isDate(self, equalTo: other, toGranularity: .month) }
    func sameDay(as other: Date) -> Bool { deCalendar.isDate(self, inSameDayAs: other) }
    func adding(days: Int) -> Date { deCalendar.date(byAdding: .day, value: days, to: self) ?? self }
    func adding(months: Int) -> Date { deCalendar.date(byAdding: .month, value: months, to: self) ?? self }
}

func minutes(_ time: String) -> Int? {
    let parts = time.split(separator: ":").compactMap { Int($0) }
    return parts.count == 2 ? parts[0] * 60 + parts[1] : nil
}

// MARK: - Termine

enum Role: String, Codable, CaseIterable, Hashable {
    case scan, lead, car

    var label: String {
        switch self {
        case .scan: return "Scannt"
        case .lead: return "Verantwortung"
        case .car: return "Holt Auto ab"
        }
    }
    var icon: String {
        switch self {
        // Dashicons aus WordPress, wie im Slider des Teammitglieds in Städte
        case .scan: return "smartphone"
        case .lead: return "diplomhut"
        case .car: return "auto"
        }
    }
}

struct Member: Identifiable, Codable, Hashable {
    var id: Int
    var first: String
    var last: String
    var residence: String?      // Wohnort aus "Meine Daten"; nil = nicht gepflegt
    var phone: String
    var roles: [Role] = []
    /// Zuordnung aus Städte (pp_city_team), sobald die Website sie liefert.
    var startLocation: String = ""
    var endLocation: String = ""

    var name: String { first + " " + last }
    var isOS: Bool { residence == "Osnabrück" }
    var pillColor: Color {
        guard residence != nil else { return Theme.greyPill }
        return isOS ? Theme.osPill : Theme.orange
    }
}

/// Parken aus Städte: pp_loc_preise.start_parken / end_parken, *_parken_hinweis, *_parken_maps.
struct Parking: Codable, Hashable {
    var hint: String
    var mapsURL: String?
}

struct Location: Identifiable, Codable, Hashable {
    var id: Int
    var name: String
    var address: String
    var openingHours: String
    var contactName: String
    var contactPhone: String
    var mapsURL: String?
    var parking: Parking?       // nil = Schalter "Parken" in Städte aus
    /// "Ansprechpartner" oder "Inhaber": ohne eigenen Ansprechpartner liefert die Website den Inhaber (wie in Städte).
    var contactRole: String? = nil
}

struct StartGroup: Identifiable, Codable, Hashable {
    var id: Int
    var location: Location
    var time: String            // Startzeit "18:00"
    var memberIDs: [Int]
    /// Endlocation dieses Starts (pp_location), falls die Stadt mehrere hat.
    var end: Location? = nil
    /// Mehrere Endlocations zu einem Start, falls die Website sie als Liste liefert.
    var ends: [Location]? = nil
}

enum EventType: String, Codable, Hashable {
    case bbsc, cbsc

    var title: String { self == .bbsc ? "Bier Bachelor" : "Cocktail Bachelor" }
    var icon: String { self == .bbsc ? "mug" : "wineglass" }
    var color: Color { self == .bbsc ? Theme.button : Theme.orange }
}

struct ScheduleItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var time: String
    var text: String
    /// Wer ist dran (dritte Spalte im Ablaufplan der Dispo-Mail), z. B. "Alle".
    var who: String = ""
}

struct Event: Identifiable, Codable, Hashable {
    var id: Int
    var date: Date
    var city: String
    var type: EventType
    var departure: String       // Abfahrt Osnabrück "15:00"
    var endFrom: String         // Ende von
    var endTo: String           // Ende bis
    var end: Location
    var starts: [StartGroup]
    var members: [Member]
    var needOS: Int
    var needCity: Int
    var registered: Bool
    var schedule: [ScheduleItem]
    var cars: [String]
    var scheduleNote: String
    var hotel: String?          // nur gesetzt, wenn wirklich gebucht
    var dispoUpdated: String?
    var dispoChanges: String?
    /// Ist-Zahlen wie im Backend (pp_city_team ohne Fotografen), sobald die Website sie liefert.
    var countOS: Int? = nil
    var countCity: Int? = nil
    /// Vom Mitarbeiter bestätigte Leitfaden-Abschnitte für diesen Termin (Schlüssel aus Leitfaden.sections), sobald die Website sie speichert.
    var guideAccepted: [String]? = nil
    /// Aufbau, solange der Ablaufplan noch nicht von der Website kommt.
    var setupFallback: String? = nil

    var osCount: Int { countOS ?? members.filter(\.isOS).count }
    var cityCount: Int { countCity ?? (members.count - members.filter(\.isOS).count) }
    var quotaOS: String { "\(osCount)|\(needOS)" }
    var quotaCity: String { "\(cityCount)|\(needCity)" }
    var quotaTotal: String { "\(osCount + cityCount)|\(needOS + needCity)" }
    var route: String { starts.map(\.location.name).joined(separator: " / ") + (ends.isEmpty ? "" : " → " + ends.map(\.name).joined(separator: " / ")) }

    /// Personen, die der Startlocation dieses Starts zugeordnet sind.
    func startTeam(_ group: StartGroup) -> [Member] { group.memberIDs.compactMap { member($0) } }
    /// Personen an einer Endlocation. Liefert die Website die Zuordnung je Person, gilt sie.
    /// Sonst sind es dieselben Personen wie an den Starts, die zu dieser Endlocation führen.
    func endTeam(_ location: Location) -> [Member] {
        let name = location.name.lowercased()
        if members.contains(where: { !$0.endLocation.isEmpty }) {
            return members.filter { $0.endLocation.lowercased() == name }
        }
        var seen = Set<Int>()
        return starts
            .filter { group in ends(of: group).contains { $0.name.lowercased() == name } }
            .flatMap { startTeam($0) }
            .filter { seen.insert($0.id).inserted }
    }
    /// Ob eine Person schon einer Start- oder Endlocation zugeordnet ist.
    func isAssigned(_ id: Int) -> Bool {
        starts.contains { $0.memberIDs.contains(id) } || (member(id).map { !$0.startLocation.isEmpty || !$0.endLocation.isEmpty } ?? false)
    }
    /// Wie in der Dispo-Mail: Es fehlt noch mindestens eine Zuordnung.
    var hasUnassigned: Bool { !members.isEmpty && members.contains { !isAssigned($0.id) } }

    /// Aufbau aus dem Ablaufplan der Website (Zeile "Aufbau"), sonst leer.
    var setupTime: String { schedule.first { $0.text == "Aufbau" }?.time ?? setupFallback ?? "" }
    /// Früheste Startzeit aller Starts.
    var firstStartTime: String { starts.map(\.time).filter { !$0.isEmpty }.min() ?? "" }
    /// "18:00 Uhr" oder "TBA", wenn die Website noch keine Zeit liefert (wie im Plugin).
    static func clock(_ time: String) -> String { time.isEmpty ? "TBA" : "\(time) Uhr" }

    /// Endlocations eines Starts: die eigenen, sonst die des Termins.
    func ends(of group: StartGroup) -> [Location] {
        (group.ends ?? [group.end ?? end]).filter { !$0.name.isEmpty }
    }
    /// "Start → Ende"; ohne bekannte Endlocation nur der Start.
    func routeText(_ group: StartGroup) -> String {
        let targets = ends(of: group).map(\.name)
        return targets.isEmpty ? group.location.name : "\(group.location.name) → \(targets.joined(separator: " / "))"
    }
    /// Route mit den Symbolen aus Städte: Pin vor der Startlocation, Diplomhut vor der Endlocation.
    func routeLabel(_ group: StartGroup) -> Text {
        let targets = ends(of: group).map(\.name)
        let start = Text(Image("pin")).baselineOffset(-4) + Text(" " + group.location.name)
        guard !targets.isEmpty else { return start }
        return start + Text("  →  ") + Text(Image("diplomhut")).baselineOffset(-4) + Text(" " + targets.joined(separator: " / "))
    }

    /// Alle Endlocations des Termins ohne Dopplungen und ohne leere Einträge.
    var ends: [Location] {
        var seen = Set<String>()
        let all = starts.flatMap { ends(of: $0) } + (starts.isEmpty ? [end] : [])
        return all.filter { !$0.name.isEmpty && seen.insert($0.name.lowercased()).inserted }
    }

    func member(_ id: Int) -> Member? { members.first { $0.id == id } }
    func group(of memberID: Int) -> (index: Int, group: StartGroup)? {
        for (index, group) in starts.enumerated() where group.memberIDs.contains(memberID) { return (index, group) }
        return nil
    }
    var startDate: Date { date.at(departure) }
    var endDate: Date {
        let end = date.at(endTo)
        return end < startDate ? end.adding(days: 1) : end
    }
}

// Tolerantes Lesen: fehlende Rollen und fehlende IDs der Ablaufzeilen sind kein Fehler.
extension Member {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        first = try c.decode(String.self, forKey: .first)
        last = try c.decodeIfPresent(String.self, forKey: .last) ?? ""
        residence = try c.decodeIfPresent(String.self, forKey: .residence)
        phone = try c.decodeIfPresent(String.self, forKey: .phone) ?? ""
        roles = (try? c.decode([Role].self, forKey: .roles)) ?? []
        startLocation = try c.decodeIfPresent(String.self, forKey: .startLocation) ?? ""
        endLocation = try c.decodeIfPresent(String.self, forKey: .endLocation) ?? ""
    }
}

extension ScheduleItem {
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = (try? c.decode(UUID.self, forKey: .id)) ?? UUID()
        time = try c.decodeIfPresent(String.self, forKey: .time) ?? ""
        text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        who = try c.decodeIfPresent(String.self, forKey: .who) ?? ""
    }
}

// MARK: - Stunden (Q Timesheet)

/// Status aus qts_team_hours.state
enum EntryState: Int, Codable, Hashable {
    case offen = 0, gesperrt, bestaetigt, rueckfrage, abgelehnt

    var label: String {
        switch self {
        case .offen: return "Offen"
        case .gesperrt: return "Gesperrt"
        case .bestaetigt: return "Bestätigt"
        case .rueckfrage: return "Rückfrage"
        case .abgelehnt: return "Abgelehnt"
        }
    }
    var color: Color {
        switch self {
        case .offen: return Theme.button
        case .gesperrt: return Theme.muted
        case .bestaetigt: return Color(hex: 0x0D6832)
        case .rueckfrage: return Color(hex: 0xA05A00)
        case .abgelehnt: return Theme.danger
        }
    }
    var editable: Bool { self == .offen || self == .rueckfrage }
}

struct HourEntry: Identifiable, Codable, Hashable {
    var id: Int
    var date: Date
    var start: String
    var end: String
    var pause: Double
    var travel: Double
    var driver: Bool
    var place: String
    var task: String
    var note: String = ""
    var state: EntryState = .offen
    var hint: String?           // Rückfrage-Text der Abrechnung

    /// Arbeitszeit ohne Reise
    var work: Double {
        guard let from = minutes(start), var to = minutes(end) else { return 0 }
        if to <= from { to += 24 * 60 }
        return max(0, Double(to - from) / 60 - pause)
    }
    var total: Double { work + travel }
}

struct TemplateLine: Codable, Hashable {
    var dayOffset: Int
    var start: String
    var end: String
    var pause: Double
    var place: String
    var task: String
}

struct HourTemplate: Identifiable, Codable, Hashable {
    var id: Int
    var name: String
    var active: Bool
    var lines: [TemplateLine]
}

struct HourDefaults: Codable, Hashable {
    var start = "17:00"
    var end = "24:00"
    var pause = 1.5
    var travel = 0.0
    var driver = false
    var place = ""
    var task = ""
    var note = ""
}

// MARK: - Urlaub

enum VacationKind: String, Codable, CaseIterable, Hashable {
    case urlaub = "Urlaub", krankheit = "Krankheit", fortbildung = "Fortbildung"
}

enum VacationState: String, Codable, Hashable {
    case beantragt = "Beantragt", genehmigt = "Genehmigt", abgelehnt = "Abgelehnt"

    var color: Color {
        switch self {
        case .beantragt: return Color(hex: 0xA05A00)
        case .genehmigt: return Color(hex: 0x0D6832)
        case .abgelehnt: return Theme.danger
        }
    }
}

struct VacationRequest: Identifiable, Codable, Hashable {
    var id: Int
    var kind: VacationKind
    var from: Date
    var to: Date
    var note: String
    var state: VacationState = .beantragt

    /// Arbeitstage Montag bis Freitag
    var days: Int {
        var count = 0
        var day = from
        while day <= to {
            let weekday = deCalendar.component(.weekday, from: day)
            if weekday != 1 && weekday != 7 { count += 1 }
            day = day.adding(days: 1)
        }
        return count
    }
}

// MARK: - Profil, FAQ

struct Profile: Codable, Hashable {
    var memberID: Int
    var first: String
    var last: String
    var address: String
    var zip: String
    var city: String
    var email: String
    var phone: String
    var shirt: String
    var registrationType: String
    var role: String
    var isAdmin: Bool
    var hourlyRate: Double
    var monthLimit: Double
    var vacationDays: Int
}

struct FAQItem: Identifiable, Hashable {
    var id = UUID()
    var question: String
    var answer: String
}

struct FAQSection: Identifiable, Hashable {
    var id = UUID()
    var title: String
    var items: [FAQItem]
}

/// Inhalt des Admin-Screens "Dispo bearbeiten"
struct Dispo: Codable, Hashable {
    var departure: String
    var cars: String
    var schedule: String
    var note: String
}
