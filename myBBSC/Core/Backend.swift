import Foundation

enum AppConfig {
    /// true = Beispieldaten aus MockData. Auf false stellen, sobald die REST-Endpunkte in den Plugins stehen.
    static let useMock = true
    static let baseURL = URL(string: "https://www.bierbachelor.com/wp-json")!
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
    func requestVacation(_ request: VacationRequest) async throws
    func saveProfile(_ profile: Profile) async throws
    func requestRegistrationType(_ type: String, message: String) async throws
    func sendMessage(eventID: Int, title: String, body: String, whatsapp: Bool) async throws
    func saveDispo(eventID: Int, dispo: Dispo, push: Bool, email: Bool, whatsapp: Bool) async throws
    func registerDevice(token: String) async throws
}

struct MockBackend: Backend {
    func login(user: String, password: String) async throws -> Profile { MockData.profile }
    func events() async throws -> [Event] { MockData.events }
    func register(eventID: Int) async throws {}
    func hours() async throws -> [HourEntry] { MockData.hours }
    func saveHour(_ entry: HourEntry) async throws {}
    func lockMonth(year: Int, month: Int) async throws {}
    func vacations() async throws -> [VacationRequest] { MockData.vacations }
    func requestVacation(_ request: VacationRequest) async throws {}
    func saveProfile(_ profile: Profile) async throws {}
    func requestRegistrationType(_ type: String, message: String) async throws {}
    func sendMessage(eventID: Int, title: String, body: String, whatsapp: Bool) async throws {}
    func saveDispo(eventID: Int, dispo: Dispo, push: Bool, email: Bool, whatsapp: Bool) async throws {}
    func registerDevice(token: String) async throws {}
}

enum APIError: Error {
    case http(Int)
    case invalidResponse
}

/// Geplante Endpunkte. Namespaces: mybbsc/v1 (myBBSC), qts/v1 (Q Timesheet). Die Termin-Daten liefert myBBSC aus Städte.
final class RestBackend: Backend {
    private var token: String?

    private struct LoginResponse: Decodable { let token: String; let profile: Profile }
    private struct Empty: Decodable {}

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()
    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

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
        guard (200..<300).contains(http.statusCode) else { throw APIError.http(http.statusCode) }
        if T.self == Empty.self, let empty = Empty() as? T { return empty }
        return try Self.decoder.decode(T.self, from: data)
    }

    func login(user: String, password: String) async throws -> Profile {
        let response: LoginResponse = try await call("POST", "mybbsc/v1/login", body: ["username": user, "password": password])
        token = response.token
        return response.profile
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
    func saveDispo(eventID: Int, dispo: Dispo, push: Bool, email: Bool, whatsapp: Bool) async throws {
        struct Payload: Encodable { let dispo: Dispo; let push: Bool; let email: Bool; let whatsapp: Bool }
        let _: Empty = try await call("POST", "mybbsc/v1/events/\(eventID)/dispo", body: Payload(dispo: dispo, push: push, email: email, whatsapp: whatsapp))
    }
    func registerDevice(token: String) async throws {
        let _: Empty = try await call("POST", "mybbsc/v1/devices", body: ["token": token, "platform": "ios"])
    }
}
