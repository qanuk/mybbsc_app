import XCTest

/// Klickt die Demo einmal durch und legt Screenshots der wichtigsten Bildschirme ab (Ordner aus SHOT_DIR).
/// Vorbild: DemoFlowTests der Prost! Scan App.
final class DemoFlowTests: XCTestCase {
    private let app = XCUIApplication()
    private var shot = 0

    override func setUp() { continueAfterFailure = false }

    private func snap(_ name: String) {
        shot += 1
        Thread.sleep(forTimeInterval: 1.0)
        guard let dir = ProcessInfo.processInfo.environment["SHOT_DIR"] else { return }
        let file = URL(fileURLWithPath: dir).appendingPathComponent(String(format: "%02d-%@.png", shot, name))
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
    }

    private func tap(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 15), "Knopf fehlt: \(label)", file: file, line: line)
        button.tap()
    }

    func testDemoFlow() {
        app.launchArguments += ["-AppleLanguages", "(de)", "-AppleLocale", "de_DE"]
        app.launch()

        // Anmeldeseite: Demo starten, Hinweis bestätigen
        XCTAssertTrue(app.buttons["Demo starten"].waitForExistence(timeout: 30))
        tap("Demo starten")
        tap("Verstanden")

        // 1 Terminliste (der erste Termin ist aufgeklappt)
        XCTAssertTrue(app.buttons["Details"].firstMatch.waitForExistence(timeout: 15))
        snap("termine")

        // 2 Termin, Übersicht
        tap("Details")
        XCTAssertTrue(app.buttons["Leitfaden"].firstMatch.waitForExistence(timeout: 10))
        snap("termin-uebersicht")

        // 3 Team mit Aufgaben
        tap("Team")
        snap("team")

        // 4 Orte & Fahrt
        tap("Orte & Fahrt")
        snap("orte-und-fahrt")

        // 5 Ablauf
        tap("Ablauf")
        snap("ablauf")
        tap("Schließen")

        // 6 Stunden
        let hoursTab = app.tabBars.buttons["Stunden"]
        XCTAssertTrue(hoursTab.waitForExistence(timeout: 10))
        hoursTab.tap()
        snap("stunden")

        // Zum Schluss abmelden: Die Demo hinterlässt nichts.
        app.tabBars.buttons["Profil"].tap()
        tap("Ausloggen")
        XCTAssertTrue(app.buttons["Demo starten"].waitForExistence(timeout: 10))
    }
}
