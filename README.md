# myBBSC App (iOS)

Mitarbeiter-App für den Bier Bachelor: zu Terminen eintragen, Dispo lesen, Stunden buchen, Urlaub beantragen.
Stand 0.2.0: angebunden an bierbachelor.com (myBBSC, Q Timesheet, Städte).

## Starten

1. Xcode 16 oder neuer auf dem Mac, dann `myBBSC.xcodeproj` öffnen.
2. Oben ein iPhone als Simulator wählen und mit dem Play-Knopf starten.
3. Anmelden mit deinem Zugang von bierbachelor.com.
4. Für ein echtes iPhone: Ziel „myBBSC" > Signing & Capabilities > dein Team wählen. Die Bundle-ID ist `com.hoersaalevents.mybbsc`.

Falls Xcode die Projektdatei nicht öffnet: `brew install xcodegen`, dann im Ordner `xcodegen generate`. Die `project.yml` liegt bei.

Wichtig: Der Code wurde ohne Mac geschrieben und nur auf Syntax geprüft, nicht kompiliert. Beim ersten Build können einzelne Fehler auftauchen.

## Aufbau

| Ordner | Inhalt |
|---|---|
| `myBBSC/App` | Einstieg, Reiterleiste (Termine, Stunden, Urlaub, FAQ, Profil) |
| `myBBSC/Core` | Farben und Bausteine (`Theme`), Datenmodelle, `AppStore`, `Backend`, Beispieldaten |
| `myBBSC/Views` | Alle Screens |
| `myBBSC/Assets.xcassets` | App-Icon (Platzhalter), Wortmarke, Figuren |

## Was drin ist

- Anmelden im Look von bierbachelor.com
- Termine: Filter Alle / Meine und Stadt, aufklappbare Karten, Team-Bubbles (hellblau Osnabrück, orange anderer Wohnort, grau kein Wohnort), Rollen-Symbole, eigener Name mit Rahmen
- Termin mit fünf Reitern (Übersicht, Team, Orte & Fahrt, Ablauf, Leitfaden), Pfeile zum nächsten Reiter, Parken je Location, Hotel nur wenn gebucht
- Eintragen mit Datenprüfung. Austragen gibt es nicht, danach steht „Dabei"
- Kontakt per Tipp auf einen Namen: Anrufen und WhatsApp
- Kalender: Apple-Dialog und .ics-Datei für Outlook, Erinnerung 2 Stunden vor Abfahrt
- Admin: Dispo bearbeiten und Team informieren, Nachricht an Team
- Stunden: Liste, Woche, Kalender, Eintrag erfassen, Rückfrage, Monat sperren, Vorlagen, Standardwerte
- Urlaub mit Antrag, FAQ mit Suche, Profil mit Anmeldeart ändern

## Echte Daten

Seit 0.2.0 spricht die App standardmäßig mit `https://www.bierbachelor.com/wp-json` (`RestBackend` in `Core/Backend.swift`). In Debug-Builds gibt es auf dem Anmelde-Screen den Schalter „Beispieldaten verwenden (nur Test)".

- Der Anmelde-Token liegt im iOS-Schlüsselbund. Mit „Angemeldet bleiben" startet die App direkt in die Terminliste.
- Passt eine Antwort der Website nicht zur App, zeigt die Meldung das betroffene Feld. Diese Meldung bitte weitergeben.
- Achtung: Es gibt keine Testumgebung. Eintragen, Speichern und Sperren schreiben in die echten Daten.

Diese Endpunkte nutzt die App:

| Methode | Pfad | Plugin | Zweck |
|---|---|---|---|
| POST | `mybbsc/v1/login` | myBBSC | Anmeldung, liefert Token und Profil |
| GET | `mybbsc/v1/events` | myBBSC (Daten aus Städte) | Termine mit Starts, Team, Rollen, Locations, Parken, Ablauf |
| POST | `mybbsc/v1/events/{id}/register` | myBBSC | Eintragen |
| POST | `mybbsc/v1/events/{id}/dispo` | myBBSC / Städte | Dispo speichern, Team per Push, E-Mail, WhatsApp informieren |
| POST | `mybbsc/v1/events/{id}/message` | myBBSC | Nachricht an Team (nur Admins) |
| POST | `mybbsc/v1/me` | myBBSC | Meine Daten speichern |
| POST | `mybbsc/v1/me/registration-type` | myBBSC | Anmeldeart-Wunsch per E-Mail ans Büro |
| POST | `mybbsc/v1/devices` | myBBSC | Geräte-Token für Push |
| GET, POST | `qts/v1/hours` | Q Timesheet | Stunden lesen und speichern |
| POST | `qts/v1/hours/lock` | Q Timesheet | Monat sperren |
| GET, POST | `qts/v1/vacation` | Q Timesheet | Urlaub lesen und beantragen |

Die Feldnamen der JSON-Antworten entsprechen den Strukturen in `Core/Models.swift`. Datumswerte im ISO-8601-Format.

Parken kommt aus Städte ab 2.1.171: `start_parken` / `end_parken`, `*_parken_hinweis`, `*_parken_maps` in `pp_loc_preise`.

## Noch offen

- Push: Anmeldung des Geräts bei Apple (APNs) und die Push-Berechtigung fehlen noch. Dafür braucht es das Apple-Developer-Konto und den Endpunkt `devices`.
- Bilder: Wortmarke, Figuren und App-Icon sind Ausschnitte aus der Browseransicht. Bitte durch die Originaldateien ersetzen (Icon: 1024 × 1024 px ohne Transparenz).
- FAQ-Texte aus myBBSC übernehmen, Leitfaden-Text als Feld in Städte pflegen.
- Platzhalter in eckigen Klammern (Adressen, Öffnungszeiten, Ansprechpartner, Parkhinweise) kommen später aus Städte.

## Gestaltung

Schrift: die iOS-Systemschrift (SF Pro), keine eigene Schriftdatei.
Farben in `Core/Theme.swift`: Website-Blau `#53A8CF`, Knöpfe `#2F7FA6`, Kopf-Hellton `#E7F7F7`, Orange `#FF9859`, Osnabrück-Bubble `#38B5CF`, „Dabei" `#1BD89E`.
