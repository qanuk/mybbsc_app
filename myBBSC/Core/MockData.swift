import Foundation

/// Beispieldaten für die erste Version. Eckige Klammern stehen für Werte, die später aus Städte kommen.
enum MockData {
    static let profile = Profile(memberID: 1, first: "Daniel", last: "Klusmann", address: "Wiesenstraße 2", zip: "49074",
                                 city: "Osnabrück", email: "daniel@hoersaal-events.de", phone: "+49 170 1234567", shirt: "L",
                                 registrationType: "Minijob", role: "Stadtverantwortlicher Osnabrück", isAdmin: true,
                                 hourlyRate: 14, monthLimit: 43, vacationDays: 25)

    // MARK: Team

    private static func person(_ id: Int, _ first: String, _ last: String, _ residence: String?, _ roles: [Role]) -> Member {
        Member(id: id, first: first, last: last, residence: residence, phone: "+49 171 23456\(String(format: "%02d", id))", roles: roles)
    }

    static let people: [String: Member] = {
        let list = [
            person(1, "Daniel", "Klusmann", "Osnabrück", [.lead, .car]),
            person(2, "Lena", "Schmidt", "Osnabrück", [.scan]),
            person(3, "Jonas", "Weber", "Osnabrück", [.car]),
            person(4, "Sara", "Meyer", "Osnabrück", [.scan, .lead]),
            person(5, "Finn", "Becker", "Osnabrück", [.car]),
            person(6, "Mara", "Koch", "Bielefeld", []),
            person(7, "Mia", "Hoffmann", "Köln", [.scan]),
            person(8, "Tim", "Schulz", "Köln", []),
            person(9, "Ole", "Wagner", "Osnabrück", [.scan]),
            person(10, "Jule", "Braun", "Hamburg", [.lead]),
            person(11, "Nele", "Krüger", "Oldenburg", [.scan]),
            person(12, "Ben", "Lange", "Essen", [.car]),
            person(13, "Kim", "Vogel", "Essen", [.scan])
        ]
        return Dictionary(uniqueKeysWithValues: list.map { ($0.first, $0) })
    }()

    private static func members(_ names: [String]) -> [Member] { names.compactMap { people[$0] } }
    private static func ids(_ names: [String]) -> [Int] { names.compactMap { people[$0]?.id } }

    // MARK: Locations

    private static func location(_ id: Int, _ name: String, parking: Bool) -> Location {
        Location(id: id, name: name, address: "[Adresse]", openingHours: "[Öffnungszeit]", contactName: "[Name]",
                 contactPhone: "+49 000 000000", mapsURL: "https://maps.google.com/?q=" + (name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""),
                 parking: parking ? Parking(hint: "[Parkhinweis]", mapsURL: "https://maps.google.com/?q=Parkplatz") : nil)
    }

    private static func schedule(_ departure: String, _ start: String, _ end: String) -> [ScheduleItem] {
        [ScheduleItem(time: departure, text: "Abfahrt Osnabrück"),
         ScheduleItem(time: start, text: "Start"),
         ScheduleItem(time: end, text: "Ende, Abbau")]
    }

    // MARK: Termine

    static let events: [Event] = [
        Event(id: 1, date: makeDate(2027, 1, 8), city: "Osnabrück", type: .bbsc, departure: "18:30", endFrom: "23:00", endTo: "01:00",
              end: location(10, "Alando", parking: true),
              starts: [StartGroup(id: 11, location: location(11, "Grüner Jäger", parking: false), time: "19:00", memberIDs: ids(["Daniel", "Lena", "Jonas"])),
                       StartGroup(id: 12, location: location(12, "Hausbrauerei Rampendahl", parking: true), time: "19:30", memberIDs: ids(["Sara", "Finn", "Mara"]))],
              members: members(["Daniel", "Lena", "Jonas", "Sara", "Finn", "Mara"]), needOS: 6, needCity: 2, registered: true,
              schedule: schedule("18:30", "19:00", "00:00"), cars: [], scheduleNote: "", hotel: nil,
              dispoUpdated: nil, dispoChanges: nil),
        Event(id: 2, date: makeDate(2027, 1, 9), city: "Köln", type: .bbsc, departure: "15:00", endFrom: "23:00", endTo: "01:00",
              end: location(20, "Papa Joe's Klimperkasten", parking: true),
              starts: [StartGroup(id: 21, location: location(21, "Brauhaus Früh am Dom", parking: true), time: "18:00", memberIDs: ids(["Lena", "Mia"])),
                       StartGroup(id: 22, location: location(22, "Gaffel am Dom", parking: false), time: "18:30", memberIDs: ids(["Jonas", "Tim"]))],
              members: members(["Lena", "Jonas", "Mia", "Tim"]), needOS: 4, needCity: 4, registered: false,
              schedule: [ScheduleItem(time: "14:45", text: "Treffpunkt am Büro"), ScheduleItem(time: "15:00", text: "Abfahrt Osnabrück"),
                         ScheduleItem(time: "17:15", text: "Ankunft, Aufbau am Start"), ScheduleItem(time: "18:00", text: "Start"),
                         ScheduleItem(time: "23:30", text: "Ende, Abbau")],
              cars: ["Auto 1 · Fahrer: Lena", "Auto 2 · Fahrer: Jonas"], scheduleNote: "", hotel: nil,
              dispoUpdated: "07.01.2027, 14:32 Uhr", dispoChanges: "Abfahrt, Team"),
        Event(id: 3, date: makeDate(2027, 1, 10), city: "Hamburg", type: .cbsc, departure: "13:30", endFrom: "23:00", endTo: "01:00",
              end: location(30, "Zum Silbersack", parking: false),
              starts: [StartGroup(id: 31, location: location(31, "Gröninger", parking: true), time: "18:00", memberIDs: ids(["Sara", "Finn", "Ole", "Jule"]))],
              members: members(["Sara", "Finn", "Ole", "Jule"]), needOS: 3, needCity: 4, registered: false,
              schedule: schedule("13:30", "18:00", "23:30"), cars: ["Auto 1 · Fahrer: Finn"], scheduleNote: "", hotel: nil,
              dispoUpdated: nil, dispoChanges: nil),
        Event(id: 4, date: makeDate(2027, 1, 15), city: "Oldenburg", type: .bbsc, departure: "17:45", endFrom: "23:00", endTo: "01:00",
              end: location(40, "Cubes", parking: true),
              starts: [StartGroup(id: 41, location: location(41, "Marvin's", parking: false), time: "19:00", memberIDs: ids(["Jonas", "Nele"]))],
              members: members(["Jonas", "Nele"]), needOS: 2, needCity: 4, registered: false,
              schedule: schedule("17:45", "19:00", "00:00"), cars: ["Auto 1 · Fahrer: Jonas"], scheduleNote: "", hotel: nil,
              dispoUpdated: nil, dispoChanges: nil),
        Event(id: 5, date: makeDate(2027, 1, 16), city: "Essen", type: .bbsc, departure: "15:30", endFrom: "23:00", endTo: "01:00",
              end: location(50, "Hotel Shanghai", parking: false),
              starts: [StartGroup(id: 51, location: location(51, "Rü", parking: true), time: "18:00", memberIDs: ids(["Daniel", "Sara", "Ben"])),
                       StartGroup(id: 52, location: location(52, "Rü", parking: true), time: "18:30", memberIDs: ids(["Finn", "Kim"]))],
              members: members(["Daniel", "Sara", "Finn", "Ben", "Kim"]), needOS: 3, needCity: 5, registered: true,
              schedule: schedule("15:30", "18:00", "23:30"), cars: ["Auto 1 · Fahrer: Daniel"], scheduleNote: "", hotel: nil,
              dispoUpdated: nil, dispoChanges: nil)
    ]

    // MARK: Stunden

    static let hours: [HourEntry] = [
        HourEntry(id: 1, date: makeDate(2027, 1, 16), start: "17:30", end: "23:30", pause: 0.5, travel: 1.5, driver: true, place: "Essen", task: "Einlass"),
        HourEntry(id: 2, date: makeDate(2027, 1, 15), start: "10:00", end: "14:00", pause: 0, travel: 0, driver: false, place: "Osnabrück", task: "Büro"),
        HourEntry(id: 3, date: makeDate(2027, 1, 9), start: "18:00", end: "23:30", pause: 0.5, travel: 2, driver: true, place: "Köln", task: "Einlass",
                  state: .rueckfrage, hint: "Lena und Jonas haben 18:30 Uhr eingetragen. Bitte Startzeit prüfen, im Team abstimmen und neu sperren."),
        HourEntry(id: 4, date: makeDate(2027, 1, 8), start: "19:00", end: "00:30", pause: 0.5, travel: 0, driver: false, place: "Osnabrück", task: "Gruppenführung", state: .bestaetigt),
        HourEntry(id: 5, date: makeDate(2027, 1, 3), start: "12:00", end: "13:00", pause: 0.5, travel: 0, driver: false, place: "Osnabrück", task: "Merch", state: .abgelehnt)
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
        VacationRequest(id: 1, kind: .urlaub, from: makeDate(2027, 2, 20), to: makeDate(2027, 2, 27), note: "Skiurlaub", state: .beantragt),
        VacationRequest(id: 2, kind: .fortbildung, from: makeDate(2027, 3, 14), to: makeDate(2027, 3, 14), note: "Erste Hilfe", state: .beantragt),
        VacationRequest(id: 3, kind: .urlaub, from: makeDate(2027, 3, 29), to: makeDate(2027, 4, 2), note: "Ostern", state: .genehmigt),
        VacationRequest(id: 4, kind: .krankheit, from: makeDate(2027, 1, 12), to: makeDate(2027, 1, 13), note: "Krank", state: .genehmigt),
        VacationRequest(id: 5, kind: .urlaub, from: makeDate(2027, 1, 9), to: makeDate(2027, 1, 9), note: "Kurztrip", state: .abgelehnt)
    ]

    // MARK: FAQ (Texte aus dem myBBSC-Plugin übernehmen, hier nur der Stand aus den Mockups)

    static let faq: [FAQSection] = [
        FAQSection(title: "Anmeldung & Datev", items: [
            FAQItem(question: "Anmeldung bei Datev", answer: "Die Anmeldung passiert über Datev und wird von Adrien und Daniel angestoßen. Du bekommst einen Link, halte Sozialversicherungsnummer und Krankenkasse bereit. Privat versichert? Bitte E-Mail an info@hoersaal-events.de."),
            FAQItem(question: "Warum zahle ich Steuern (Steuerklasse 6)?", answer: "[Antwort aus myBBSC]"),
            FAQItem(question: "Welche Anmeldearten gibt es?", answer: "[Antwort aus myBBSC]")]),
        FAQSection(title: "Gehalt & Abrechnung", items: [
            FAQItem(question: "Wann wird das Gehalt ausgezahlt?", answer: "[Antwort aus myBBSC]"),
            FAQItem(question: "Wo kann ich meine Lohnabrechnung abrufen?", answer: "[Antwort aus myBBSC]"),
            FAQItem(question: "Warum habe ich kein Gehalt erhalten?", answer: "[Antwort aus myBBSC]")]),
        FAQSection(title: "Stundenbuchung", items: [
            FAQItem(question: "Bis wann muss ich meine Stunden eintragen?", answer: "[Antwort aus myBBSC]")])
    ]
}

/// Fester Text aus der Dispo-Mail. Später ein zentral gepflegtes Feld in Städte.
enum Leitfaden {
    static let lead = (title: "Wichtigste Frage beim Start",
                       text: "Wäre ich Kunde, fänd ich das hier cool & professionell? Sichtbare Müllsäcke, offene Kisten, unordentlicher Aufbau: alles vermeiden.")

    static let sections: [(title: String, items: [String])] = [
        ("Kleidung", ["Unsere #Prost-Pulli oder T-Shirt anziehen (sonst nochmal Adrien / Daniel ansprechen)",
                      "Alternativ: komplett schwarz (Hoodie, Jacke, Top)"]),
        ("Technik & Material", ["Handy zum Scannen aus dem Büro mitnehmen",
                                "SumUp geprüft und mit dem Eventhandy verbunden",
                                "Musikbox mitnehmen, wenn es keine Musik am Start gibt"]),
        ("Wichtige Aufgaben vor und nach dem Start", ["Kassenbuch wird durch Start-Verantwortliche VOR und NACH dem Start gepflegt: alle Zeilen, Anzahl Abendkasse, Anzahl Jutebeutel, unterer Bereich",
                                                      "Zu jedem City-Guide einen Drink-Responsibility-Flyer herausgeben",
                                                      "Abendkasse ist eigentlich immer möglich"]),
        ("Aufbau & Abbau (Start + Ende)", ["Gesamtes Team baut auf und ab, jeder fasst mit an",
                                           "Start- und Endlocation mit dem Aufbau unserer Materialien fotografieren",
                                           "Direkt nach dem Abbau gemeinsam evaluieren und Sprachnachricht an Daniel oder Adrien"]),
        ("Umgang mit Equipment", ["Behandelt alles so, als wäre es euer eigenes.",
                                  "Wenn etwas klemmt (Gestänge vom Pavillon, Rückwand): nicht reißen!"]),
        ("Goodies", ["Upseller online im Verkauf: Jutebeutel, T-Shirt, Hoodie, Patch, Diplomhut",
                     "Auf der Packliste steht, was gekauft wurde; die Produkte seht ihr auch auf dem Scanner",
                     "Der Gast bekommt sie proaktiv von der Person am Scanner und soll nicht nachfragen müssen"]),
        ("Abschlussprüfung", ["Immer kreativ",
                              "Fotowand so aufstellen, dass Gäste Selfies machen können",
                              "Keine Fotos von Abschlussprüfungen!"])
    ]

    static let howTos: [(title: String, url: String)] = [
        ("Kassenbuch", "https://drive.google.com/open?id=1bKKgdP9DvXolIFoJ_jHuXrRlR_E9P76S&usp=drive_fs"),
        ("Tanken Volvo", "https://drive.google.com/open?id=1_2FRwJ9stFIDye2C0mHXSnX3LxqWxxWJ&usp=drive_fs"),
        ("Mietwagen: Abholung", "https://drive.google.com/open?id=1aqttNtf24L8gWYG7fpYJopp88T9O1Kx9&usp=drive_fs"),
        ("Ablaufplan für vor Ort", "https://drive.google.com/open?id=1_2Z81mZYfMfwKk1XQf1dlZT8iHgBaqYj&usp=drive_fs"),
        ("Generell + Fotos von Starts / Ends", "https://drive.google.com/open?id=1_0nrf-GrN_yx5rswR-Blzcc61QC3jKjd&usp=drive_fs")
    ]

    static let fixed = (departure: ["Abfahrt: hörsaal events, Wiesenstraße 2, Osnabrück (außer in OS, dann direkt an den Bars)",
                                    "Abholung Autos bei Brehe: Hannoversche Str. 41, Osnabrück",
                                    "Das bzw. die Autos stehen ab 12:00 Uhr bereit"],
                        driving: ["Bitte nutzt Google Maps (auf allen Eventhandys installiert).",
                                  "Ladekabel & Powerbank liegen bereit."],
                        openingHint: "Die Uhrzeiten sind die regulären Öffnungszeiten. Wenn es nach 17 Uhr ist, öffnen die Locations nach Absprache für uns und den Aufbau früher.",
                        examHint: "Hinweis: Die Abschlussprüfung kann auch im Raucherbereich stattfinden.",
                        degrees: ["Bachelor + Master: 5 Stunden", "Doktor + Habilitation: 6 Stunden"],
                        endHint: "Achtet darauf, wann die letzten Gruppen gestartet sind: Endzeit = Startzeit + Dauer = früher nach Hause fahren.")
}
