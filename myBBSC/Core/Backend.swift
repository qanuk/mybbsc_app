import Foundation
import Security

enum AppConfig {
    /// Echte Daten sind der Standard. Beispieldaten lassen sich in Debug-Builds auf dem Anmelde-Screen einschalten.
    static var useMock: Bool { UserDefaults.standard.bool(forKey: "useMock") }
    static let baseURL = URL(string: "https://www.bierbachelor.com/wp-json")!
}

/// Sicherer Speicher für den Anmelde-Token (iOS-Schlüsselbund).
enum Keychain {
    private static let service = "io.qanuk.mybbsc"

    private static func query(_ key: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: key]
    }

    static func set(_ value: Data?, for key: String) {
        SecItemDelete(query(key) as CFDictionary)
        guard let value else { return }
        var item = query(key)
        item[kSecValueData as String] = value
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(item as CFDictionary, nil)
    }

    static func get(_ key: String) -> Data? {
        var item = query(key)
        item[kSecReturnData as String] = true
        item[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(item as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }
}

/// Alles, was die App vom Server braucht. MockBackend und RestBackend erfüllen dasselbe Protokoll.
protocol Backend {
    func login(user: String, password: String) async throws -> Profile
    func events() async throws -> [Event]
    func register(eventID: Int) async throws
    func hours() async throws -> [HourEntry]
    func saveHour(_ entry: HourEntry) async throws
    func lockMonth(year: Int, month: Int) async throws
    func vacations() async throws -> [VacationRequest]
    /// Arbeitsorte und Aufgaben aus Q Timesheet (qts_job_sites, qts_tasks).
    func options() async throws -> HourOptions
    func requestVacation(_ request: VacationRequest) async throws
    func saveProfile(_ profile: Profile) async throws
    func requestRegistrationType(_ type: String, message: String) async throws
    func sendMessage(eventID: Int, title: String, body: String, whatsapp: Bool) async throws
    func saveDispo(eventID: Int, dispo: Dispo, push: Bool, email: Bool, whatsapp: Bool) async throws
    /// Team automatisch zuordnen nach den Regeln aus Städte ("Automatisch zuordnen" im Stadt-Slider). Liefert die Zusammenfassung.
    func autoAssign(eventID: Int) async throws -> String
    /// Speichert die bestätigten Leitfaden-Abschnitte je Person, Stadt und Event.
    func acceptGuide(eventID: Int, sections: [String]) async throws
    func registerDevice(token: String) async throws
    /// Gespeicherte Anmeldung ("Angemeldet bleiben"), falls vorhanden.
    func restoreSession() -> Profile?
    func remember(_ profile: Profile, keep: Bool)
    func signOut()
}

struct MockBackend: Backend {
    func login(user: String, password: String) async throws -> Profile { MockData.profile }
    func events() async throws -> [Event] { MockData.events }
    func register(eventID: Int) async throws {}
    func hours() async throws -> [HourEntry] { MockData.hours }
    func saveHour(_ entry: HourEntry) async throws {}
    func lockMonth(year: Int, month: Int) async throws {}
    func vacations() async throws -> [VacationRequest] { MockData.vacations }
    func options() async throws -> HourOptions { HourOptions(places: ["Essen", "Hamburg", "Köln", "Oldenburg", "Osnabrück"], tasks: ["Büro", "Einlass", "Gruppenführung", "Merch"]) }
    func requestVacation(_ request: VacationRequest) async throws {}
    func saveProfile(_ profile: Profile) async throws {}
    func requestRegistrationType(_ type: String, message: String) async throws {}
    func sendMessage(eventID: Int, title: String, body: String, whatsapp: Bool) async throws {}
    func saveDispo(eventID: Int, dispo: Dispo, push: Bool, email: Bool, whatsapp: Bool) async throws {}
    func autoAssign(eventID: Int) async throws -> String { "Beispieldaten: keine Zuordnung geändert." }
    func acceptGuide(eventID: Int, sections: [String]) async throws {}
    func registerDevice(token: String) async throws {}
    func restoreSession() -> Profile? { nil }
    func remember(_ profile: Profile, keep: Bool) {}
    func signOut() {}
}

/// Auswahllisten für die Stundenerfassung, kommen von der Website.
struct HourOptions: Codable {
    var places: [String]
    var tasks: [String]
}

enum APIError: Error {
    case http(Int, String?)
    case invalidResponse
}

extension Error {
    /// Verständliche Meldung, die auch zeigt, woran es liegt.
    var userMessage: String {
        if let api = self as? APIError {
            switch api {
            case .http(401, let message), .http(403, let message):
                return message ?? "Benutzername oder Passwort stimmt nicht, oder die Anmeldung ist abgelaufen."
            case .http(429, let message): return message ?? "Zu viele Fehlversuche. Bitte später erneut versuchen."
            case .http(404, _): return "Schnittstelle nicht gefunden (404). Ist das Plugin auf bierbachelor.com aktuell?"
            case .http(let code, let message): return "Fehler \(code)" + (message.map { ": " + $0 } ?? "")
            case .invalidResponse: return "Unerwartete Antwort der Website."
            }
        }
        if let decoding = self as? DecodingError {
            switch decoding {
            case .keyNotFound(let key, let context):
                return "Antwort passt nicht zur App: Feld „\(key.stringValue)“ fehlt (\(context.codingPath.map(\.stringValue).joined(separator: ".")))."
            case .typeMismatch(_, let context), .valueNotFound(_, let context), .dataCorrupted(let context):
                return "Antwort passt nicht zur App: \(context.codingPath.map(\.stringValue).joined(separator: ".")) \(context.debugDescription)"
            @unknown default:
                return "Antwort passt nicht zur App."
            }
        }
        if self is URLError { return "Keine Verbindung zu bierbachelor.com." }
        return localizedDescription
    }
}

/// Geplante Endpunkte. Namespaces: mybbsc/v1 (myBBSC), qts/v1 (Q Timesheet). Die Termin-Daten liefert myBBSC aus Städte.
final class RestBackend: Backend {
    private var token: String? = Keychain.get("token").flatMap { String(data: $0, encoding: .utf8) }

    private struct LoginResponse: Decodable { let token: String; let profile: Profile }
    private struct Empty: Decodable {}

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()
    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        // Nimmt ISO 8601 und die üblichen MySQL-Formate an.
        decoder.dateDecodingStrategy = .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            if let date = ISO8601DateFormatter().date(from: text) { return date }
            let formatter = DateFormatter()
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone(identifier: "Europe/Berlin")
            for format in ["yyyy-MM-dd'T'HH:mm:ssXXXXX", "yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd"] {
                formatter.dateFormat = format
                if let date = formatter.date(from: text) { return date }
            }
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Datum nicht lesbar: \(text)"))
        }
        return decoder
    }()

    private struct ErrorBody: Decodable { let message: String? }

    private func call<T: Decodable>(_ method: String, _ path: String, body: (any Encodable)? = nil) async throws -> T {
        var request = URLRequest(url: AppConfig.baseURL.appendingPathComponent(path))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let body {
            request.httpBody = try Self.encoder.encode(body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else {
            throw APIError.http(http.statusCode, (try? JSONDecoder().decode(ErrorBody.self, from: data))?.message)
        }
        if T.self == Empty.self, let empty = Empty() as? T { return empty }
        return try Self.decoder.decode(T.self, from: data)
    }

    func login(user: String, password: String) async throws -> Profile {
        let response: LoginResponse = try await call("POST", "mybbsc/v1/login", body: ["username": user, "password": password])
        token = response.token
        return response.profile
    }

    func restoreSession() -> Profile? {
        guard token != nil, let data = Keychain.get("profile") else { return nil }
        return try? JSONDecoder().decode(Profile.self, from: data)
    }

    func remember(_ profile: Profile, keep: Bool) {
        Keychain.set(keep ? token?.data(using: .utf8) : nil, for: "token")
        Keychain.set(keep ? (try? JSONEncoder().encode(profile)) : nil, for: "profile")
    }

    func signOut() {
        token = nil
        Keychain.set(nil, for: "token")
        Keychain.set(nil, for: "profile")
    }
    func events() async throws -> [Event] { try await call("GET", "mybbsc/v1/events") }
    func register(eventID: Int) async throws {
        let _: Empty = try await call("POST", "mybbsc/v1/events/\(eventID)/register")
    }
    func hours() async throws -> [HourEntry] { try await call("GET", "qts/v1/hours") }
    func saveHour(_ entry: HourEntry) async throws {
        let _: Empty = try await call("POST", "qts/v1/hours", body: entry)
    }
    func lockMonth(year: Int, month: Int) async throws {
        let _: Empty = try await call("POST", "qts/v1/hours/lock", body: ["year": year, "month": month])
    }
    func vacations() async throws -> [VacationRequest] { try await call("GET", "qts/v1/vacation") }
    func options() async throws -> HourOptions { try await call("GET", "qts/v1/options") }
    func requestVacation(_ request: VacationRequest) async throws {
        let _: Empty = try await call("POST", "qts/v1/vacation", body: request)
    }
    func saveProfile(_ profile: Profile) async throws {
        let _: Empty = try await call("POST", "mybbsc/v1/me", body: profile)
    }
    func requestRegistrationType(_ type: String, message: String) async throws {
        let _: Empty = try await call("POST", "mybbsc/v1/me/registration-type", body: ["type": type, "message": message])
    }
    func sendMessage(eventID: Int, title: String, body: String, whatsapp: Bool) async throws {
        struct Payload: Encodable { let title: String; let body: String; let whatsapp: Bool }
        let _: Empty = try await call("POST", "mybbsc/v1/events/\(eventID)/message", body: Payload(title: title, body: body, whatsapp: whatsapp))
    }
    func autoAssign(eventID: Int) async throws -> String {
        struct Reply: Decodable { let summary: String? }
        let result: Reply = try await call("POST", "mybbsc/v1/events/\(eventID)/auto-assign")
        return result.summary ?? ""
    }

    func acceptGuide(eventID: Int, sections: [String]) async throws {
        struct Payload: Encodable { let sections: [String] }
        let _: Empty = try await call("POST", "mybbsc/v1/events/\(eventID)/guide", body: Payload(sections: sections))
    }

    func saveDispo(eventID: Int, dispo: Dispo, push: Bool, email: Bool, whatsapp: Bool) async throws {
        struct Payload: Encodable { let dispo: Dispo; let push: Bool; let email: Bool; let whatsapp: Bool }
        let _: Empty = try await call("POST", "mybbsc/v1/events/\(eventID)/dispo", body: Payload(dispo: dispo, push: push, email: email, whatsapp: whatsapp))
    }
    func registerDevice(token: String) async throws {
        let _: Empty = try await call("POST", "mybbsc/v1/devices", body: ["token": token, "platform": "ios"])
    }
}
