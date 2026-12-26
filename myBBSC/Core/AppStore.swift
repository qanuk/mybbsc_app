import SwiftUI

/// Zentraler Zustand der App. Änderungen wirken sofort lokal und gehen danach an das Backend.
@MainActor
final class AppStore: ObservableObject {
    @Published var profile: Profile?
    @Published var events: [Event] = [] {
        // In der Demo werden keine Erinnerungen geplant.
        didSet { if !isDemo { Reminders.sync(events) } }
    }
    @Published var hours: [HourEntry] = []
    @Published var templates: [HourTemplate] = []
    @Published var vacations: [VacationRequest] = []
    @Published var defaults = HourDefaults()
    @Published var loginError: String?
    @Published var isBusy = false

    let faq: [FAQSection] = FAQContent.sections
    /// Arbeitsorte und Aufgaben kommen aus Q Timesheet. Ohne Schnittstelle bleiben die Listen leer.
    @Published var places: [String] = []
    @Published var tasks: [String] = []

    @Published var notice: String?

    private let rest = RestBackend()
    private var api: any Backend = MockBackend()

    init() {
        api = AppConfig.useMock ? MockBackend() : rest
        // "Angemeldet bleiben": gespeicherte Anmeldung übernehmen und Daten nachladen
        if let saved = api.restoreSession() {
            profile = saved
            Task { await loadAll() }
        }
    }

    /// Demo mit erfundenen Daten: alles nur im Arbeitsspeicher, nichts geht an den Server oder in den Schlüsselbund.
    @Published private(set) var isDemo = false

    func startDemo() {
        isDemo = true
        api = MockBackend()
        loginError = nil
        notice = nil
        showCodeField = false
        events = MockData.events
        hours = MockData.hours
        vacations = MockData.vacations
        places = MockData.options.places
        tasks = MockData.options.tasks
        profile = MockData.profile
    }

    var isLoggedIn: Bool { profile != nil }
    var myID: Int { profile?.memberID ?? -1 }
    var isAdmin: Bool { profile?.isAdmin ?? false }

    // MARK: Anmeldung

    /// Nach einer abgelehnten Anmeldung zeigt die Anmeldeseite das Feld für den Zwei-Faktor-Code.
    @Published var showCodeField = false

    func login(user: String, password: String, code: String = "") async {
        isBusy = true
        loginError = nil
        defer { isBusy = false }
        isDemo = false
        api = AppConfig.useMock ? MockBackend() : rest
        do {
            // Wordfence nimmt den Zwei-Faktor-Code direkt hinter dem Passwort an.
            let digits = code.filter(\.isNumber)
            let loaded = try await api.login(user: user, password: password + digits)
            showCodeField = false
            // Zugangsdaten nur nach erfolgreicher Anmeldung und nur im iOS-Schlüsselbund merken.
            let keepCredentials = UserDefaults.standard.object(forKey: "saveCredentials") as? Bool ?? true
            Keychain.set(keepCredentials ? user.data(using: .utf8) : nil, for: "loginUser")
            Keychain.set(keepCredentials ? password.data(using: .utf8) : nil, for: "loginPassword")
            events = try await api.events()
            api.remember(loaded, keep: UserDefaults.standard.object(forKey: "keepLoggedIn") as? Bool ?? true)
            profile = loaded
            await loadTimesheet()
        } catch {
            loginError = error.userMessage
            if case APIError.http(401, _) = error { showCodeField = true }
        }
    }

    /// Termine, Stunden und Urlaub neu laden (auch per Herunterziehen).
    func loadAll() async {
        do {
            events = try await api.events()
            notice = nil
        } catch {
            if case APIError.http(401, _) = error { logout(); return }
            notice = error.userMessage
        }
        await loadTimesheet()
    }

    /// Stunden und Urlaub kommen aus Q Timesheet. Fehlt dessen Schnittstelle, bleiben die Termine nutzbar.
    private func loadTimesheet() async {
        do {
            if AppConfig.useMock { templates = MockData.templates }
            let options = try await api.options()
            places = options.places
            tasks = options.tasks
            hours = try await api.hours()
            vacations = try await api.vacations()
        } catch {
            notice = "Stunden und Urlaub konnten nicht geladen werden. " + error.userMessage
        }
    }

    func logout() {
        api.signOut()
        isDemo = false
        api = AppConfig.useMock ? MockBackend() : rest
        profile = nil
        events = []
        hours = []
        vacations = []
        notice = nil
    }

    // MARK: Termine

    func event(_ id: Int) -> Event? { events.first { $0.id == id } }

    /// Eintragen. Austragen gibt es bewusst nicht.
    func register(_ eventID: Int) {
        guard let index = events.firstIndex(where: { $0.id == eventID }), let profile else { return }
        events[index].registered = true
        if events[index].member(profile.memberID) == nil {
            events[index].members.append(Member(id: profile.memberID, first: profile.first, last: profile.last,
                                                residence: profile.city, phone: profile.phone))
        }
        Task { try? await api.register(eventID: eventID) }
    }

    // MARK: Leitfaden bestätigen (je Person, Stadt und Event)

    /// Hochgezählt bei jeder Bestätigung, damit die Ansichten neu zeichnen.
    @Published private var guideVersion = 0

    private func guideKey(_ eventID: Int) -> String { "guide-\(myID)-\(eventID)" }

    /// Bestätigte Abschnitte: was die Website kennt, plus was auf diesem Gerät bestätigt wurde.
    func guideAccepted(_ eventID: Int) -> Set<String> {
        _ = guideVersion
        let local = isDemo ? [] : UserDefaults.standard.stringArray(forKey: guideKey(eventID)) ?? []
        let remote = event(eventID)?.guideAccepted ?? []
        return Set(local).union(remote)
    }

    func setGuide(_ eventID: Int, section: String, accepted: Bool) {
        var all = guideAccepted(eventID)
        if accepted { all.insert(section) } else { all.remove(section) }
        let list = all.sorted()
        if !isDemo { UserDefaults.standard.set(list, forKey: guideKey(eventID)) }
        if let index = events.firstIndex(where: { $0.id == eventID }) { events[index].guideAccepted = list }
        guideVersion += 1
        // Die Website speichert es, sobald sie den Endpunkt hat. Bis dahin gilt die Bestätigung auf diesem Gerät.
        Task { try? await api.acceptGuide(eventID: eventID, sections: list) }
    }

    func guideDone(_ eventID: Int) -> Bool { guideAccepted(eventID).isSuperset(of: Leitfaden.allKeys) }

    /// Eingetragene müssen den Leitfaden bestätigen, bevor sie Orte & Fahrt und Ablauf sehen.
    func guideLocked(_ event: Event) -> Bool { event.registered && !guideDone(event.id) }

    /// Erinnert wird erst, wenn die Person zugeordnet ist.
    func guideNag(_ event: Event) -> Bool { guideLocked(event) && event.isAssigned(myID) }

    var guideNagCount: Int { events.filter { guideNag($0) }.count }

    /// Ordnet das Team nach den Regeln aus Städte zu und lädt die Termine neu. Liefert den Text für die Rückmeldung.
    func autoAssign(_ eventID: Int) async -> String {
        do {
            let summary = try await api.autoAssign(eventID: eventID)
            await loadAll()
            return summary.isEmpty ? "Das Team wurde zugeordnet." : summary
        } catch {
            return error.userMessage
        }
    }

    func saveDispo(_ eventID: Int, dispo: Dispo, push: Bool, email: Bool, whatsapp: Bool) {
        guard let index = events.firstIndex(where: { $0.id == eventID }) else { return }
        var changes: [String] = []
        if events[index].departure != dispo.departure { changes.append("Abfahrt") }
        let cars = dispo.cars.split(separator: "\n").map(String.init)
        if events[index].cars != cars { changes.append("Autos") }
        let schedule: [ScheduleItem] = dispo.schedule.split(separator: "\n").map { line in
            let parts = line.split(separator: " ", maxSplits: 1).map(String.init)
            return ScheduleItem(time: parts.first ?? "", text: parts.count > 1 ? parts[1] : "")
        }
        if events[index].schedule.map(\.text) != schedule.map(\.text) || events[index].schedule.map(\.time) != schedule.map(\.time) {
            changes.append("Ablauf")
        }
        if events[index].scheduleNote != dispo.note { changes.append("Hinweise") }
        events[index].departure = dispo.departure
        events[index].cars = cars
        events[index].schedule = schedule
        events[index].scheduleNote = dispo.note
        events[index].dispoUpdated = Fmt.make("dd.MM.yyyy, HH:mm").string(from: Date()) + " Uhr"
        events[index].dispoChanges = changes.isEmpty ? nil : changes.joined(separator: ", ")
        Task { try? await api.saveDispo(eventID: eventID, dispo: dispo, push: push, email: email, whatsapp: whatsapp) }
    }

    func sendMessage(_ eventID: Int, title: String, body: String, whatsapp: Bool) {
        Task { try? await api.sendMessage(eventID: eventID, title: title, body: body, whatsapp: whatsapp) }
    }

    // MARK: Stunden

    func entries(in month: Date) -> [HourEntry] {
        hours.filter { $0.date.sameMonth(as: month) }.sorted { $0.date > $1.date }
    }

    func newEntry(on date: Date) -> HourEntry {
        HourEntry(id: (hours.map(\.id).max() ?? 0) + 1, date: date, start: defaults.start, end: defaults.end,
                  pause: defaults.pause, travel: defaults.travel, driver: defaults.driver,
                  place: defaults.place, task: defaults.task, note: defaults.note)
    }

    func save(_ entry: HourEntry) {
        if let index = hours.firstIndex(where: { $0.id == entry.id }) {
            hours[index] = entry
        } else {
            hours.append(entry)
        }
        Task { try? await api.saveHour(entry) }
    }

    func lock(month: Date) {
        for index in hours.indices where hours[index].date.sameMonth(as: month) && hours[index].state == .offen {
            hours[index].state = .gesperrt
        }
        let parts = deCalendar.dateComponents([.year, .month], from: month)
        Task { try? await api.lockMonth(year: parts.year ?? 0, month: parts.month ?? 0) }
    }

    func apply(_ template: HourTemplate, on date: Date) {
        for line in template.lines {
            var entry = newEntry(on: date.adding(days: line.dayOffset))
            entry.start = line.start
            entry.end = line.end
            entry.pause = line.pause
            entry.travel = 0
            entry.place = line.place
            entry.task = line.task
            save(entry)
        }
    }

    // MARK: Urlaub, Profil

    func request(_ vacation: VacationRequest) {
        var request = vacation
        request.id = (vacations.map(\.id).max() ?? 0) + 1
        vacations.insert(request, at: 0)
        Task { try? await api.requestVacation(request) }
    }

    func save(_ newProfile: Profile) {
        profile = newProfile
        Task { try? await api.saveProfile(newProfile) }
    }

    func requestRegistrationType(_ type: String, message: String) {
        Task { try? await api.requestRegistrationType(type, message: message) }
    }
}
