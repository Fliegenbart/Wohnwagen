# CamperReady 1.0 für iPhone · 31. Dezember 2026

**Version 1.0 (5) wurde am 31. Dezember 2026 um 17:55 Uhr MEZ erneut eingereicht.** App Store Connect bestätigte für diesen Build „Warten auf Prüfung“. Die Antwort mit allen sieben Punkten und der Datei `CamperReady-1.0-5.mp4` ist im Prüfthread als zweite Nachricht sichtbar. In der Antwort und den Prüfanmerkungen ist die tatsächliche Geräteversion iOS 27.2.1 angegeben. Die automatische Veröffentlichung nach Genehmigung ist ausgewählt. Apples Entscheidung steht noch aus.

Der UI-Test mit Build 4 hat einen Absturz nach dem Beenden des Scannerbeispiels und Schließen des Scanners ausgelöst. SwiftUI griff über eine alte Zeilenbindung auf einen bereits geleerten Index zu. Build 5 prüft die Identität des Dokuments und der Zeile bei jedem Zugriff. Derselbe Test erreicht jetzt nach dem Schließen die Camperhilfe und die Seite „Wasser“. Die 122 Tests je Sprache liefen ohne Fehler. Den separaten UI-Test mit einem gestarteten iPhone-Simulator und dem Ruby-Gem xcodeproj ausführen.

```sh
bash Scripts/ScannerUITest/run.sh "$SIMULATOR_UDID"
```

[Versionsentwurf](https://appstoreconnect.apple.com/apps/6853715353/distribution/ios/version/inflight) · [Prüfbericht](https://appstoreconnect.apple.com/apps/6853715353/distribution/reviewsubmissions/details/22c8592e-d407-4139-9a51-676b580b29a9) · [TestFlight](https://appstoreconnect.apple.com/apps/6853715353/testflight/ios)

## Rückfrage zu Richtlinie 2.1

Apple hat Build 3 am 30. Dezember zurückgewiesen und sieben Informationen angefordert. Die Antworten zu Punkten 2 bis 7 stehen auch in den [Store-Texten](App-Store-Metadata.md#app-review-notes).

- Der Test auf einem physischen iPhone 17 Pro Max mit iOS 27.2.1 bestand am 31. Dezember um 17:28 Uhr MEZ. Der Ablauf dauerte 51 Sekunden und führte vom Testfahrzeug über Garage, Mietmodus, Abfahrt und Scannerbeispiel zur illustrierten Wasserhilfe. Der Scanner ließ sich ohne Absturz schließen.
- Die für Apple vorbereitete MP4-Datei beginnt mit dem App-Start. Der private Home-Bildschirm vor dem Start wurde entfernt. Laufzeit 48,875 Sekunden, H.264, 792 × 1720, ohne Ton. Das Video und die Geräteprotokolle verbleiben außerhalb des Repositorys.
- Apple verlangt die neueste iOS-Version. Das [Apple-Verzeichnis](https://support.apple.com/de-de/100100) nennt am 31. Dezember 27.3.1. Die Anmerkungen und die gesendete Antwort nennen die tatsächlich aufgezeichnete Version 27.2.1. Falls eine neue Aufnahme erfolgt, beide Anhänge und beide Texte anpassen.
- Die fünf englischen Bilder aus App-Store/Screenshots-63/en wurden hochgeladen und nach erneutem Laden in der richtigen Reihenfolge bestätigt. Die drei anderen Sprachen enthalten jeweils fünf Bilder der bisherigen Serie.
- Zwei Abstürze von Build 1 unter macOS 26.4.1 zeigen einen Zugriff auf den geschützten Stackbereich im SwiftUI-Rendering. Der Mac ist im Entwicklungsprofil nicht registriert, daher konnte der lokale Test von Build 4 auf dem Mac nicht starten. Die Mac-Vertriebseinstellung ist unverändert.

## Übergabe

[Auf einem neuen Mac starten](MacBook.md) · [Store-Material](../App-Store) · [Mietmodus und Camperhilfe](Mietvertrag-und-Camperhilfe.md)

## Store-Einstellungen

- Apple-ID 6853715353, Bundle-ID und SKU `com.camperready.app`. iPhone ab iOS 17. Alle vier App-Namen lauten CamperReady. Primärsprache Englisch (UK), dazu Deutsch, Französisch und Niederländisch. Kategorien Reisen und Dienstprogramme. Globale Alterseinstufung 4+ mit möglichen regionalen Abweichungen.
- Alle vier Beschreibungen wurden um den Mietmodus ergänzt. Die bisherigen Links zu Support und Datenschutz bleiben erhalten.
- Einmalkauf, 4,99 € im Basisland Deutschland. Kein Abo und keine In-App-Käufe. Lokale Preisanpassungen durch Apple. Genau 29 Länder sind für den Start vorgesehen. Es sind alle 27 EU-Staaten sowie die Schweiz und das Vereinigte Königreich.
- Prüferkontakt privat hinterlegt. Kein Login erforderlich. Der Vertrag für gebührenpflichtige Apps, die beiden angezeigten Steuerformulare und der DSA-Eintrag waren im Geschäftskonto aktiv.
- [Support mit Impressum](https://fliegenbart.github.io/Wohnwagen/de.html) und [Datenschutz](https://fliegenbart.github.io/Wohnwagen/privacy-de.html) beschreiben die lokale Vertragsverarbeitung. Alle acht HTML-Seiten wurden nach der Veröffentlichung mit dem Stand auf gh-pages verglichen.

## Technische Prüfung von Build 4

- iPhone 17 Simulator mit iOS 26.4. Alle 121 Tests pro Sprache liefen erfolgreich. Die 484 Testausführungen sind vier Sprachläufe derselben Suite. 862 Katalogeinträge einschließlich Kamerazugriff wurden in vier Sprachen geprüft.
- 329 Katalogeinträge, davon 201 mit technischen Daten. 153 bieten mindestens eine Variante mit allen vier technischen Werten. Daten nur nach Prüfung übernehmen.
- Signiertes Release-Archiv mit geprüfter Bundle-ID, Buildnummer und Sprachen. Xcode meldete beim Upload einen Hinweis auf die künftige SDK-Anforderung ab April 2027. Der Upload war erfolgreich.
- Der Scanner fordert eine erneute Bestätigung nach Änderungen. Schlecht lesbare Bilder und Handschrift können weiterhin Lücken oder falsche Vorschläge erzeugen. [Messwerte und Grenzen](Scannervergleich.md)
- Die Ansicht für Achslast und Reserve wurde in vier Sprachen auf 6,3 Zoll geprüft. Eine Simulatorprüfung ersetzt keinen Gerätetest.
- Gewicht und Reserve sind Schätzungen. Achslasten, Stützlast und Zugfahrzeug gesondert prüfen. Ausgaben werden in Euro geführt. Karten benötigen Internet. Keine eingebaute Synchronisierung.
