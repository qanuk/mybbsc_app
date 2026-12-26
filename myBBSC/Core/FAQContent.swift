import Foundation

/// FAQ 1:1 aus dem myBBSC-Plugin (admin/pages/mybbsc-faq.php, Stand 1.2.20).
/// Fett und Links stehen als Markdown im Text.
enum FAQContent {
    static let intro = "Fehlen Antworten oder auch Fragen? Dann einfach bei Daniel melden!"

    static let sections: [FAQSection] = [
        FAQSection(title: "Anmeldung & Datev", items: [
            FAQItem(question: "Anmeldung bei Datev - Hinterlegung der Daten",
                    answer: "Die Anmeldung von dir passiert bei uns über Datev. Das müssen Adrien und Daniel initiieren.\n\nIn der Regel bekommst du einen Link zum Anmelden, wo du all deine Daten ausfüllen / bereithalten solltest:\n• Sozialversicherungsnummer\n• Versicherung\n\n**Privat Versichert?**\nBitte eine gesetzliche angeben und anschließend eine E-Mail an info@hoersaal-events.de schicken."),
            FAQItem(question: "Warum zahle ich Steuern (z.B. Steuerklasse 6)?",
                    answer: "Wenn nicht angegeben wird, dass es hier der Hauptjob ist, landet man automatisch in Steuerklasse VI.\n\nDie Lohnsteuer bekommst du meist komplett zurück, wenn du sonst keine weiteren steuerpflichtigen Einnahmen hattest."),
            FAQItem(question: "Welche Anmeldearten gibt es?",
                    answer: "**Werkstudent:** Kein weiterer Job, flexible Arbeitszeit\n**Minijobber:** Klassisch 520€, idealerweise keine weiteren Jobs\n**Kurzfristig:** Weitere Nebenjobs möglich, hohe Lohnsteuer (bis 40%)\n**Freelancer:** Gewerbe anmelden + Steuererklärung, volle Flexibilität\n\n[Aktuelle Liste in Google Drive](https://drive.google.com/file/d/12-HjfLfeyxLiTMOCv_ffKmJ-VNJ5Pxxr/view?usp=share_link)"),
        ]),
        FAQSection(title: "Gehalt & Abrechnung", items: [
            FAQItem(question: "Wann wird das Gehalt ausgezahlt?",
                    answer: "Die Stunden müssen bis zum letzten Tag des Monats im Q-Timesheet eingetragen sein.\n\n**Auszahlung:** Spätestens bis zum 15., meist schon am 10. des Folgemonats"),
            FAQItem(question: "Wo kann ich meine Lohnabrechnung abrufen?",
                    answer: "Digital bei Datev. Beim ersten Abruf brauchst du ein Passwort von hörsaal events.\n\n[Datev Login](https://apps.datev.de/ano/)"),
            FAQItem(question: "Warum habe ich kein Gehalt erhalten?",
                    answer: "Wahrscheinlich fehlt deine IBAN in Datev. Bitte prüfen und nachtragen!"),
            FAQItem(question: "Warum bekomme ich bei kurzfristig nicht das gesamte Geld?",
                    answer: "Weil eine kurzfristige Beschäftigung nur sozialversicherungsfrei ist, aber nicht steuerfrei. Viele verwechseln das mit dem Minijob. Beim Minijob (bis 603 € im Monat in 2026) zahlt der Arbeitgeber meist eine Pauschale von 2 %, und damit ist die Steuer erledigt. Auch die kurzfristige Beschäftigung ist steuerpflichtig.\n\nEs gibt zwei Wege, wie die Lohnsteuer erhoben wird:\n\n1. Individuell nach Steuerklasse (Normalfall): Der Arbeitgeber ruft deine Steuermerkmale (ELStAM) ab und zieht Lohnsteuer nach deiner Steuerklasse ab.\n• Steuerklasse I: Bei kleinen Beträgen fällt oft wenig oder gar nichts an, weil der Grundfreibetrag greift.\n• Steuerklasse VI (wenn du schon einen Hauptjob hast oder der Job als Zweitjob läuft): Hier wird ab dem ersten Euro richtig viel abgezogen. Das ist meistens der Grund für das „Warum so viel?\"\n\n2. Pauschal mit 25 %: Der Arbeitgeber kann aber auch auf die individuelle Lohnsteuererhebung verzichten und die Lohnsteuer pauschal mit 25 Prozent des Arbeitsentgelts zuzüglich Solidaritätszuschlag und ggf. Kirchensteuer erheben. Dafür muss die Beschäftigung höchstens 18 zusammenhängende Arbeitstage dauern, außerdem der Stundenlohn 19 Euro nicht übersteigen und der durchschnittliche tägliche Arbeitslohn 150 Euro nicht überschreiten. Diese Steuer trägt normalerweise der Arbeitgeber. Er kann sie aber vertraglich auf dich abwälzen.\n\nWas du tun kannst:\n• Steuer wurde nach Klasse VI oder I abgezogen: Über die Einkommensteuererklärung bekommst du zu viel gezahlte Steuer zurück, wenn dein Jahreseinkommen insgesamt niedrig ist.\n• Es wurde pauschal versteuert: Diese 25 % sind abgegolten. Du kannst sie nicht zurückholen, und der Lohn taucht auch nicht in deiner Steuererklärung auf.\n\n**Als Arbeitgeber (z. B. für Aushilfen bei den Events):**\nDie 25-%-Pauschale lohnt sich vor allem bei Leuten, die sonst in Steuerklasse VI landen würden. Bei Studis in Klasse I ist die individuelle Abrechnung meist günstiger. Im Zweifel lohnt sich eine kurze Rückfrage beim Steuerberater.\n\n[ETL: Verlängerung Zeitgrenzen bei Kurzfristigkeit 2026](https://www.etl.de/aktuelles/verlaengerung-zeitgrenzen-bei-kurzfristigkeit-2026/)\n[finanz.de: Kurzfristige Beschäftigung](https://www.finanz.de/arbeit/kurzfristige-beschaeftigung/)\n[§ 40a EStG](https://www.gesetze-im-internet.de/estg/__40a.html)"),
        ]),
        FAQSection(title: "Stundenbuchung", items: [
            FAQItem(question: "Wie buche ich meine Stunden?",
                    answer: "**Datum:** Bei BBSC/BDPL: 2 Zeilen für 2 Tage\n**Start:** Ankunft Startlocation (meist 17:00)\n**Ende:** Tag 1: 24:00, Tag 2: meist 02:00\n**Pause:** In Stunden (meist 1,5h)\n**Reisezeit:** Nur Hinfahrt, in Stunden\n**Fahrer:** 100% Gehalt (Beifahrer: 50% für Reisezeit)\n\n⚠️ Auf 15 Minuten runden! (17:00, 17:15, 17:30, 17:45)"),
            FAQItem(question: "Reisezeit eintragen",
                    answer: "Reisezeit wird AUF die Arbeitszeit gerechnet, nicht inklusive.\n\n**Beispiel:** Hannover = 1,5 Std. Reisezeit extra eintragen"),
            FAQItem(question: "Stunden im Team abstimmen",
                    answer: "Stimmt eure Arbeitszeiten im Team ab! Bei unterschiedlichen Einträgen wird meist die kleinste Zeit für alle übernommen. 😉"),
        ]),
    ]
}
