import Foundation

/// Erfundene Beispieldaten für die Demo ("Demo starten" auf der Anmeldeseite) und für Tests.
/// Keine echten Personen, Lokale, Adressen, Telefonnummern oder E-Mail-Adressen. Alles liegt nur im Arbeitsspeicher.
/// Die Telefonnummern stammen aus dem Bereich, den die Bundesnetzagentur für Film und Fernsehen freihält (0171 39200xx).
enum MockData {
    static let profile = Profile(memberID: 1, first: "Alex", last: "Muster", address: "Musterstraße 1", zip: "49074",
                                 city: "Osnabrück", email: "alex.muster@example.com", phone: "+49 171 3920001", shirt: "L",
                                 registrationType: "Minijob", role: "Mitarbeiter", isAdmin: false,
                                 hourlyRate: 14, monthLimit: 43, vacationDays: 25)

    static let options = HourOptions(places: ["Essen", "Hamburg", "Köln", "Oldenburg", "Osnabrück"],
                                     tasks: ["Prüfungen", "Scannen", "Zeugnisse"])

    // MARK: Datum (immer relativ zu heute, damit die Demo nie veraltet)

    private static let today = deCalendar.startOfDay(for: Date())
    /// Der Freitag in frühestens fünf Tagen.
    private static let friday: Date = {
        let weekday = deCalendar.component(.weekday, from: today)   // 1 = Sonntag, 6 = Freitag
        return today.adding(days: (6 - weekday + 7) % 7 + (((6 - weekday + 7) % 7) < 5 ? 7 : 0))
    }()
    /// Ein zurückliegender Tag, aber nie vor dem Ersten des laufenden Monats.
    private static func past(_ days: Int) -> Date {
        let first = deCalendar.dateInterval(of: .month, for: today)?.start ?? today
        return max(first, today.adding(days: -days))
    }

    // MARK: Team

    private static func person(_ id: Int, _ first: String, _ last: String, _ residence: String?, _ roles: [Role]) -> Member {
        Member(id: id, first: first, last: last, residence: residence, phone: "+49 171 39200\(String(format: "%02d", id))", roles: roles)
    }

    static let people: [String: Member] = {
        let list = [
            person(1, "Alex", "Muster", "Osnabrück", [.lead, .car]),
            person(2, "Lena", "Beispiel", "Osnabrück", [.scan]),
            person(3, "Jonas", "Mustermann", "Osnabrück", [.car]),
            person(4, "Sara", "Musterfrau", "Osnabrück", [.scan, .lead]),
            person(5, "Finn", "Beispiel", "Osnabrück", [.car]),
            person(6, "Mara", "Muster", "Bielefeld", []),
            person(7, "Mia", "Mustermann", "Köln", [.scan]),
            person(8, "Tim", "Beispiel", "Köln", []),
            person(9, "Ole", "Muster", "Osnabrück", [.scan]),
            person(10, "Jule", "Musterfrau", "Hamburg", [.lead]),
            person(11, "Nele", "Beispiel", "Oldenburg", [.scan]),
            person(12, "Ben", "Muster", "Essen", [.car]),
            person(13, "Kim", "Mustermann", "Essen", [.scan])
        ]
        return Dictionary(uniqueKeysWithValues: list.map { ($0.first, $0) })
    }()

    /// Team eines Termins. `end` ordnet Personen (Vorname) einer Endlocation zu.
    private static func members(_ names: [String], end: [String: String] = [:]) -> [Member] {
        names.compactMap { name in
            guard var member = people[name] else { return nil }
            member.endLocation = end[name] ?? ""
            return member
        }
    }
    private static func ids(_ names: [String]) -> [Int] { names.compactMap { people[$0]?.id } }

    // MARK: Locations (erfundene Lokale)

    private static func location(_ id: Int, _ name: String, _ street: String, _ city: String, contact: String, parking: Bool) -> Location {
        Location(id: id, name: name, address: "\(street), \(city)", openingHours: "ab 17:00 Uhr", contactName: contact,
                 contactPhone: "+49 171 39200\(String(format: "%02d", id))",
                 mapsURL: "https://maps.google.com/?q=" + (city.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""),
                 parking: parking ? Parking(hint: "Parkplatz hinter dem Haus", mapsURL: nil) : nil,
                 contactRole: "Ansprechpartner")
    }

    private static func schedule(_ departure: String, _ setup: String, _ start: String, _ teardown: String, _ exam: String) -> [ScheduleItem] {
        [ScheduleItem(time: departure, text: "Abfahrt", who: "Alle"),
         ScheduleItem(time: setup, text: "Aufbau", who: "Alle"),
         ScheduleItem(time: start, text: "Start", who: "Start-Team"),
         ScheduleItem(time: teardown, text: "Abbau", who: "Alle"),
         ScheduleItem(time: exam, text: "Prüfungsstart", who: "Ende-Team")]
    }

    // MARK: Termine

    static let events: [Event] = {
        var osnabrueck = Event(id: 1, date: friday, city: "Osnabrück", type: .bbsc, departure: "17:00", endFrom: "23:00", endTo: "01:00",
              end: location(60, "Club Beispiel", "Musterplatz 4", "Osnabrück", contact: "Chris Muster", parking: true),
              starts: [StartGroup(id: 11, location: location(61, "Kneipe Muster", "Musterstraße 12", "Osnabrück", contact: "Toni Beispiel", parking: false),
                                  time: "18:00", memberIDs: ids(["Alex", "Lena", "Jonas"])),
                       StartGroup(id: 12, location: location(62, "Brauhaus Beispiel", "Beispielweg 3", "Osnabrück", contact: "Robin Muster", parking: true),
                                  time: "18:30", memberIDs: ids(["Finn", "Mara"]))],
              members: members(["Alex", "Lena", "Jonas", "Sara", "Finn", "Mara"], end: ["Sara": "Club Beispiel"]),
              needOS: 6, needCity: 2, registered: true,
              schedule: schedule("17:00", "17:15", "18:00", "21:00", "23:00"), cars: [], scheduleNote: "", hotel: nil,
              dispoUpdated: nil, dispoChanges: nil)
        // In der Demo ist der Leitfaden für den ersten Termin schon bestätigt, damit alle Reiter sichtbar sind.
        osnabrueck.guideAccepted = Leitfaden.sections.map(\.id)

        let koeln = Event(id: 2, date: friday.adding(days: 1), city: "Köln", type: .bbsc, departure: "14:30", endFrom: "23:00", endTo: "01:00",
              end: location(70, "Club Muster", "Beispielring 8", "Köln", contact: "Kim Beispiel", parking: true),
              starts: [StartGroup(id: 21, location: location(71, "Brauhaus Muster", "Musterstraße 5", "Köln", contact: "Sam Muster", parking: true),
                                  time: "18:00", memberIDs: ids(["Lena", "Mia"])),
                       StartGroup(id: 22, location: location(72, "Kneipe Beispiel", "Beispielgasse 2", "Köln", contact: "Jo Beispiel", parking: false),
                                  time: "18:30", memberIDs: ids(["Jonas", "Tim"]))],
              members: members(["Lena", "Jonas", "Mia", "Tim"]), needOS: 4, needCity: 4, registered: false,
              schedule: schedule("14:30", "17:15", "18:00", "21:00", "23:00"),
              cars: ["Auto 1 · Fahrer: Jonas"], scheduleNote: "", hotel: nil,
              dispoUpdated: nil, dispoChanges: nil)

        let hamburg = Event(id: 3, date: friday.adding(days: 7), city: "Hamburg", type: .cbsc, departure: "13:30", endFrom: "23:00", endTo: "01:00",
              end: location(80, "Bar Beispiel", "Musterdamm 9", "Hamburg", contact: "Luca Muster", parking: false),
              starts: [StartGroup(id: 31, location: location(81, "Bar Muster", "Beispielstraße 7", "Hamburg", contact: "Nico Beispiel", parking: true),
                                  time: "18:00", memberIDs: ids(["Sara", "Finn", "Ole", "Jule"]))],
              members: members(["Sara", "Finn", "Ole", "Jule"]), needOS: 3, needCity: 4, registered: false,
              schedule: schedule("13:30", "17:15", "18:00", "21:00", "23:00"), cars: ["Auto 1 · Fahrer: Finn"], scheduleNote: "", hotel: nil,
              dispoUpdated: nil, dispoChanges: nil)

        let oldenburg = Event(id: 4, date: friday.adding(days: 8), city: "Oldenburg", type: .bbsc, departure: "16:00", endFrom: "23:00", endTo: "01:00",
              end: location(90, "Club Probe", "Musterwall 6", "Oldenburg", contact: "Maxi Muster", parking: true),
              starts: [StartGroup(id: 41, location: location(91, "Kneipe Probe", "Beispielstraße 1", "Oldenburg", contact: "Uli Beispiel", parking: false),
                                  time: "18:00", memberIDs: ids(["Jonas", "Nele"]))],
              members: members(["Jonas", "Nele"]), needOS: 2, needCity: 4, registered: false,
              schedule: schedule("16:00", "17:15", "18:00", "21:00", "23:00"), cars: ["Auto 1 · Fahrer: Jonas"], scheduleNote: "", hotel: nil,
              dispoUpdated: nil, dispoChanges: nil)

        let essen = Event(id: 5, date: friday.adding(days: 14), city: "Essen", type: .bbsc, departure: "15:00", endFrom: "23:00", endTo: "01:00",
              end: location(95, "Club Demo", "Musterallee 10", "Essen", contact: "Pat Muster", parking: false),
              starts: [StartGroup(id: 51, location: location(96, "Kneipe Demo", "Beispielplatz 2", "Essen", contact: "Charlie Beispiel", parking: true),
                                  time: "18:00", memberIDs: ids(["Alex", "Ben"])),
                       StartGroup(id: 52, location: location(97, "Brauhaus Demo", "Musterweg 11", "Essen", contact: "Jamie Muster", parking: true),
                                  time: "18:30", memberIDs: ids(["Finn", "Kim"]))],
              members: members(["Alex", "Sara", "Finn", "Ben", "Kim"], end: ["Sara": "Club Demo"]), needOS: 3, needCity: 5, registered: true,
              schedule: schedule("15:00", "17:15", "18:00", "21:00", "23:00"), cars: ["Auto 1 · Fahrer: Alex"], scheduleNote: "", hotel: nil,
              dispoUpdated: nil, dispoChanges: nil)

        return [osnabrueck, koeln, hamburg, oldenburg, essen]
    }()

    // MARK: Stunden

    static let hours: [HourEntry] = [
        HourEntry(id: 1, date: past(1), start: "17:30", end: "23:30", pause: 0.5, travel: 1.5, driver: true, place: "Essen", task: "Zeugnisse"),
        HourEntry(id: 2, date: past(2), start: "17:00", end: "23:00", pause: 0.5, travel: 0, driver: false, place: "Osnabrück", task: "Scannen"),
        HourEntry(id: 3, date: past(8), start: "18:00", end: "23:30", pause: 0.5, travel: 2, driver: true, place: "Köln", task: "Zeugnisse",
                  state: .rueckfrage, hint: "Lena und Jonas haben 18:30 Uhr eingetragen. Bitte Startzeit prüfen, im Team abstimmen und neu sperren."),
        HourEntry(id: 4, date: past(9), start: "19:00", end: "00:30", pause: 0.5, travel: 0, driver: false, place: "Osnabrück", task: "Prüfungen", state: .bestaetigt),
        HourEntry(id: 5, date: past(15), start: "17:00", end: "23:00", pause: 0.5, travel: 1, driver: false, place: "Oldenburg", task: "Scannen", state: .bestaetigt)
    ]

    static let templates: [HourTemplate] = [
        HourTemplate(id: 1, name: "Event-Nacht BBSC (2 Tage)", active: true, lines: [
            TemplateLine(dayOffset: 0, start: "17:00", end: "24:00", pause: 1.5, place: "Osnabrück", task: "Gruppenführung"),
            TemplateLine(dayOffset: 1, start: "00:00", end: "02:00", pause: 0, place: "Osnabrück", task: "Gruppenführung")]),
        HourTemplate(id: 2, name: "Büro Osnabrück", active: true, lines: [
            TemplateLine(dayOffset: 0, start: "10:00", end: "14:00", pause: 0, place: "Osnabrück", task: "Büro")]),
        HourTemplate(id: 3, name: "Merch-Aufbau", active: false, lines: [
            TemplateLine(dayOffset: 0, start: "15:30", end: "17:00", pause: 0, place: "Osnabrück", task: "Merch")])
    ]

    // MARK: Urlaub

    static let vacations: [VacationRequest] = [
        VacationRequest(id: 1, kind: .urlaub, from: today.adding(days: 40), to: today.adding(days: 47), note: "Skiurlaub", state: .beantragt),
        VacationRequest(id: 2, kind: .fortbildung, from: today.adding(days: 60), to: today.adding(days: 60), note: "Erste Hilfe", state: .beantragt),
        VacationRequest(id: 3, kind: .urlaub, from: today.adding(days: 90), to: today.adding(days: 94), note: "Kurzurlaub", state: .genehmigt),
        VacationRequest(id: 4, kind: .urlaub, from: today.adding(days: -20), to: today.adding(days: -20), note: "Kurztrip", state: .abgelehnt)
    ]
}

/// Texte 1:1 aus der Dispo-Mail (Vorlage in Städte), mit denselben Emojis. Später ein zentral gepflegtes Feld in Städte.
enum Leitfaden {
    struct Part: Identifiable {
        let id: String      // Schlüssel, unter dem die Bestätigung gespeichert wird
        let title: String
        let items: [String]
    }

    /// Jeder dieser Abschnitte muss je Stadt und Event einzeln bestätigt werden.
    static let sections: [Part] = [
        Part(id: "kleidung", title: "👕 Kleidung", items: [
            "Unsere #Prost-Pulli oder T-Shirt anziehen (💬 sonst nochmal Adrien / Daniel ansprechen)",
            "Alternativ: komplett schwarz (Hoodie, Jacke, Top)",
        ]),
        Part(id: "technik", title: "📱 Technik & Material", items: [
            "Handy zum Scannen aus dem Büro mitnehmen",
            "SumUp geprüft und ist mit dem Eventhandy verbunden",
            "Musikbox mitnehmen, wenn es keine Musik am Start gibt",
        ]),
        Part(id: "aufgaben", title: "❗ Wichtige Aufgaben vor und nach dem Start", items: [
            "Kassenbuch wird durch Start Verantwortliche VOR und NACH dem Start gepflegt (ausgefüllt): bitte alle Zeilen pflegen – Anzahl Abendkasse + Anzahl Jutebeutel + unterer Bereich",
            "Zu jedem City-Guide einen Drink-Responsibility Flyer herausgeben",
            "Abendkasse: ist eig. immer möglich",
        ]),
        Part(id: "aufbau", title: "🔧 Aufbau & Abbau (Start + Ende)", items: [
            "Gesamtes Team baut den Start Auf- & Abbau (jeder fasst mit an)",
            "Start- und Endlocation fotografieren 📸",
            "Nach Abbau: kurze Team-Evaluation + Sprachnachricht an Daniel",
            "Start- und Endlocation Aufbau unserer Materialien fotografieren",
            "Direkt nach dem Abbau gemeinsam evaluieren und Sprachnachricht an Daniel oder Adrien",
        ]),
        Part(id: "equipment", title: "🛠 Umgang mit Equipment", items: [
            "Behandelt alles so, als wäre es euer eigenes.",
            "Wenn etwas, wie das Gestänge vom Pavillon oder Rückwand, klemmt: nicht reißen!",
        ]),
        Part(id: "abschluesse", title: "🎓 Abschlüsse & Dauer", items: [
            "Bachelor + Master: 5 Stunden",
            "Doktor + Habilitation: 6 Stunden",
            "⚠️ Achtet darauf, wann die letzten Gruppen gestartet sind → Endzeit = Startzeit + Dauer = früher nach Hause fahren",
        ]),
        Part(id: "goodies", title: "💰 Goodies", items: [
            "wir haben sogenannte \"Upseller\" oder auch Gimmicks online im Verkauf",
            "auf der Packliste steht, ob es 👜 Jutebeutel, 👕 T-Shirt, 👔 Hoodie, 👾 Patch, 🎓 Diplomhut etc. als Kauf gab",
            "Die gekauften Produkte seht ihr auch auf dem Scanner! ⚠️ Der Gast bekommt dies Pro-Aktiv durch die Person am 📲 Scanner von uns und soll nicht nachfragen. Das ist ein Service von uns, dass sie ihre Produkte am Start bekommen",
        ]),
        Part(id: "pruefung", title: "📸 Abschlussprüfung", items: [
            "IMMER kreativ",
            "Fotowand so aufstellen, dass Gäste Selfies machen können",
            "❌ Keine Fotos von Abschlussprüfungen!",
        ]),
        Part(id: "frage", title: "❗ Wichtigste Frage beim Start", items: [
            "WÄRE ICH KUNDE - FÄND ICH DAS HIER COOL & PROFESSIONELL?",
            "→ Sichtbare Müllsäcke? Offene Kisten? Unordentlicher Aufbau?",
            "→ Alles vermeiden.",
        ]),
    ]

    static let allKeys: Set<String> = Set(sections.map(\.id))

    static let howTos: [(title: String, url: String)] = [
        ("Kassenbuch: HowTo", "https://drive.google.com/open?id=1bKKgdP9DvXolIFoJ_jHuXrRlR_E9P76S&usp=drive_fs"),
        ("Tanken Volvo: HowTo", "https://drive.google.com/open?id=1_2FRwJ9stFIDye2C0mHXSnX3LxqWxxWJ&usp=drive_fs"),
        ("Mietwagen: Abholung HowTo", "https://drive.google.com/open?id=1aqttNtf24L8gWYG7fpYJopp88T9O1Kx9&usp=drive_fs"),
        ("Ablaufplan für vor Ort: HowTo", "https://drive.google.com/open?id=1_2Z81mZYfMfwKk1XQf1dlZT8iHgBaqYj&usp=drive_fs"),
        ("Generell + Fotos von Start / Ends: Google Drive", "https://drive.google.com/open?id=1_0nrf-GrN_yx5rswR-Blzcc61QC3jKjd&usp=drive_fs")
    ]

    static let fixed = (departure: ["🚐 Abfahrt: hörsaal events, Wiesenstraße 2, Osnabrück ausser in OS, dann direkt an den Bars",
                                    "🚌 Abholung Autos bei Brehe: Hannoversche Str. 41, Osnabrück"],
                        carsReady: "🅿️ Das bzw. die Autos stehen ab 12:00 Uhr bereit:",
                        driving: ["🗺️ Bitte nutzt Google Maps (auf allen Eventhandys installiert).",
                                  "🔋 Ladekabel & Powerbank liegen bereit."],
                        openingHint: "⚠️ Die Uhrzeiten sind die regulären Öffnungszeiten. Wenn es nach 17 Uhr ist, öffnen die Locations nach Absprache für uns und den Aufbau früher.",
                        examHint: "Hinweis: Die Abschlussprüfung kann auch im Raucherbereich stattfinden.")
}
