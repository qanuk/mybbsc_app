import Foundation

/// Übergangslösung, bis myBBSC die Termindaten selbst vollständig liefert:
/// Startlocation, Endlocations und Startzeiten kommen aus der öffentlichen Schnittstelle des Städte-Plugins,
/// aus der auch die Website liest (pp_location und pp_time).
/// Sobald myBBSC zu einem Start die Endlocation mitschickt, wird hier nichts mehr ergänzt.
enum StaedtePublic {
    private struct City: Decodable {
        let name: String
        let city: String
    }

    private struct Info: Decodable {
        struct Pair: Decodable {
            let start: String
            let endlocation: String
        }
        struct End: Decodable {
            let name: String
            let free_times: [String]?
        }
        let start_locations: [Pair]
        let endlocations: [End]
    }

    private static func needsHelp(_ event: Event) -> Bool {
        event.starts.allSatisfy { $0.end == nil }
    }

    static func enrich(_ events: [Event]) async -> [Event] {
        guard events.contains(where: needsHelp) else { return events }
        var result = events

        // Stadtname -> Kürzel (pp_city.city), getrennt nach Event-Art.
        var codes: [EventType: [String: String]] = [:]
        for type in Set(events.map(\.type)) {
            let cities: [City] = await get("staedte_rest/v1/public/shortcodes/cities-overview",
                                           [URLQueryItem(name: "event", value: eventName(type))]) ?? []
            var map: [String: String] = [:]
            for city in cities { map[city.name.lowercased()] = city.city }
            codes[type] = map
        }

        await withTaskGroup(of: (Int, Info?).self) { group in
            for (index, event) in events.enumerated() {
                guard needsHelp(event), let code = codes[event.type]?[event.city.lowercased()] else { continue }
                let type = event.type
                group.addTask {
                    let info: Info? = await get("staedte_rest/v1/public/shortcodes/endlocation-information",
                                                [URLQueryItem(name: "city", value: code),
                                                 URLQueryItem(name: "event", value: eventName(type))])
                    return (index, info)
                }
            }
            for await (index, info) in group {
                if let info { result[index] = apply(info, to: result[index]) }
            }
        }
        return result
    }

    private static func eventName(_ type: EventType) -> String { type == .cbsc ? "CBSC" : "BBSC" }

    private static func get<T: Decodable>(_ path: String, _ query: [URLQueryItem]) async -> T? {
        var parts = URLComponents(url: AppConfig.baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        parts?.queryItems = query
        guard let url = parts?.url else { return nil }
        guard let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private static func bare(_ name: String, id: Int) -> Location {
        Location(id: id, name: name, address: "", openingHours: "", contactName: "", contactPhone: "", mapsURL: nil, parking: nil)
    }

    private static func apply(_ info: Info, to original: Event) -> Event {
        var event = original

        // Startzeiten je Endlocation, aufsteigend.
        var times: [String: [String]] = [:]
        for end in info.endlocations { times[end.name.lowercased()] = (end.free_times ?? []).sorted() }

        // Endlocations je Startlocation, in der Reihenfolge der Website.
        var order: [String] = []
        var byStart: [String: [String]] = [:]
        for pair in info.start_locations where !pair.start.isEmpty {
            let key = pair.start.lowercased()
            if byStart[key] == nil { order.append(pair.start) }
            byStart[key, default: []].append(pair.endlocation)
        }
        guard !order.isEmpty else { return event }

        var starts: [StartGroup] = []
        for (offset, name) in order.enumerated() {
            let endNames = byStart[name.lowercased()] ?? []
            var ends: [Location] = []
            for (position, endName) in endNames.enumerated() {
                if event.end.name.lowercased() == endName.lowercased() {
                    ends.append(event.end)
                } else {
                    ends.append(bare(endName, id: -(offset * 100 + position + 1)))
                }
            }
            let first = endNames.compactMap { times[$0.lowercased()]?.first }.min() ?? ""

            if var known = event.starts.first(where: { $0.location.name.lowercased() == name.lowercased() }) {
                known.ends = ends
                known.time = first
                starts.append(known)
            } else {
                starts.append(StartGroup(id: -(offset + 1), location: bare(name, id: -(10_000 + offset)), time: first, memberIDs: [], ends: ends))
            }
        }
        // Starts von myBBSC, die die Website nicht kennt, bleiben nur, wenn ihnen jemand zugeordnet ist.
        for old in event.starts where !old.memberIDs.isEmpty && !starts.contains(where: { $0.id == old.id }) {
            starts.append(old)
        }
        event.starts = starts

        // Aufbau wie in der Dispo-Mail: 1 Stunde vor der ersten Startzeit.
        if event.setupTime.isEmpty, let start = minutes(event.firstStartTime) {
            let setup = ((start - 60) % 1440 + 1440) % 1440
            event.setupFallback = String(format: "%02d:%02d", setup / 60, setup % 60)
        }
        return event
    }
}
