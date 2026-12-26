import Foundation
import UserNotifications

/// Erinnerung auf dem Gerät: 24 Stunden vor der Abfahrt eines Termins, für den man eingetragen ist.
/// Das sind lokale Mitteilungen, sie brauchen keinen Server.
enum Reminders {
    private static let prefix = "abfahrt-"

    static var enabled: Bool { UserDefaults.standard.object(forKey: "departureReminder") as? Bool ?? true }

    /// Plant die Erinnerungen neu. Wird nach jedem Laden der Termine aufgerufen.
    static func sync(_ events: [Event]) {
        let center = UNUserNotificationCenter.current()
        let mine = events.filter { $0.registered && !$0.departure.isEmpty && $0.startDate.addingTimeInterval(-24 * 3600) > Date() }

        center.getPendingNotificationRequests { pending in
            center.removePendingNotificationRequests(withIdentifiers: pending.map(\.identifier).filter { $0.hasPrefix(prefix) })
            guard enabled, !mine.isEmpty else { return }

            center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
                guard granted else { return }
                for event in mine {
                    let content = UNMutableNotificationContent()
                    content.title = "Morgen: \(event.type.title) \(event.city)"
                    content.body = body(for: event)
                    content.sound = .default

                    let fire = event.startDate.addingTimeInterval(-24 * 3600)
                    let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
                    let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
                    center.add(UNNotificationRequest(identifier: prefix + String(event.id), content: content, trigger: trigger))
                }
            }
        }
    }

    /// Abfahrt und, sobald der Ablaufplan von der Website kommt, der Aufbau.
    private static func body(for event: Event) -> String {
        var lines = ["Abfahrt: \(event.departure) Uhr"]
        if let setup = event.schedule.first(where: { $0.text == "Aufbau" }), !setup.time.isEmpty {
            lines.append("Aufbau: \(setup.time) Uhr")
        }
        return lines.joined(separator: " · ")
    }
}

/// Zeigt Mitteilungen auch an, während die App offen ist.
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationPresenter()

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
