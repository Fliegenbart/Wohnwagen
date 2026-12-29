# CamperReady 1.0 für iPhone · 29. Dezember 2026

**Stand vor App Review.** CamperReady 1.0 (3) wurde am 29. Dezember 2026 um 18:50 Uhr über den Xcode-Organizer an App Store Connect übertragen. Xcode meldete „Uploaded with warnings“ für com.camperready.app, Build 3. Die vier Store-Seiten sind vorbereitet. Die App wurde weder zur Prüfung eingereicht noch für den Verkauf freigegeben. Der laufende Test bleibt davon unabhängig.

[Versionsentwurf](https://appstoreconnect.apple.com/apps/6853715353/distribution/ios/version/inflight) · [TestFlight](https://appstoreconnect.apple.com/apps/6853715353/testflight/ios)

## Übergabe

- [Auf einem neuen Mac starten](MacBook.md) und [Store-Material ansehen](../App-Store).
- Nach der Verarbeitung in App Store Connect den Build und die Exportangaben prüfen. Vor einer Einreichung das Testfeedback auswerten, die Rechte an Inhalten und die Datenschutzangaben abschließend prüfen und die Voraussetzungen für den kostenpflichtigen Vertrieb im Apple-Konto kontrollieren.
- Apple-Einreichung und manuelle Freigabe sind eigenständige Schritte. Das Repository löst weder einen Upload noch eine Veröffentlichung der App aus.

## Im Store-Entwurf geprüft


- Apple-ID 6853715353, Bundle-ID und SKU `com.camperready.app`. iPhone ab iOS 17. Alle vier App-Namen lauten CamperReady. Primärsprache Englisch (UK), dazu Deutsch, Französisch und Niederländisch. Kategorien Reisen und Dienstprogramme. Globale Alterseinstufung 4+ mit möglichen regionalen Abweichungen.
- Jede Fassung enthält Untertitel, Werbetext, Beschreibung, Keywords, passende Support- und Datenschutzlinks. Nach Neuladen waren je fünf iPhone-Bilder in der Reihenfolge Reiseübersicht, Beladung, Listen, Kosten und Logbuch vorhanden. Der Ordner App-Store/Screenshots-63 enthält die 20 hochgeladenen Bilder mit 1206 × 2622 Pixeln. App-Store/Screenshots enthält eine zweite Vergleichsserie mit 1320 × 2868 Pixeln.
- Einmalkauf, 4,99 € im Basisland Deutschland. Kein Abo und keine In-App-Käufe. Lokale Preisanpassungen durch Apple. Genau 29 Länder sind für den Start vorgesehen. Es sind alle 27 EU-Staaten sowie die Schweiz und das Vereinigte Königreich.
- Prüferkontakt privat hinterlegt. Kein Login erforderlich. Hinweise zum Testen hinterlegt. Manuelle Veröffentlichung ausgewählt.
- [Support mit Impressum](https://fliegenbart.github.io/Wohnwagen/de.html) und [Datenschutz](https://fliegenbart.github.io/Wohnwagen/privacy-de.html) sind auf GitHub Pages erreichbar. Die Sprachwahl führt zu den anderen drei Fassungen. Die Quellen der öffentlichen Seiten liegen getrennt vom App-Code im Branch gh-pages.

## Build und Testumfang

- **Build 1** ist der frühere interne TestFlight-Build mit der alten Supportadresse. Er war als „TestFlight Internal Only“ hochgeladen worden. Für die Entwicklung den aktuellen Quellstand verwenden.
- **Build 3** ist die hochgeladene Version mit den vier öffentlichen Sprachfassungen der Links und ausschließlich mail@davidwegener.de. Der reguläre Upload an Apple ist bestätigt. Der einzige Xcode-Hinweis betraf die SDK-Anforderung ab April 2027 für künftige Uploads und Einreichungen. Dann wird laut Apple mindestens das iOS-27-SDK benötigt.
- **73 Tests je Sprache**, alle vier Läufe ohne Fehler. Der Katalog enthält 642 Einträge in vier Sprachen. Die Beispieldaten für die Store-Fotos stammen aus dem flüchtigen Debug-Speicher. Normale Installationen starten leer.
- Die zweite Aufnahme zeigt auf 6,3″ teils umbrochene Wörter in der Achslastkarte, besonders in Englisch und Niederländisch. Die Werte bleiben sichtbar. Vor der finalen Freigabe auch kleine Displays, größere Systemschrift, VoiceOver und die älteste unterstützte iOS-Version prüfen.
- Auf dem Gerät Einrichtung und Neustart, Fahrzeug- und Reisewechsel, Checklisten, Anhänge, Erinnerungen, PDF/CSV/JSON und Löschen testen. Bestehende Daten und Anhänge vor Installationswechseln separat sichern. JSON ist ein Export ohne Wiederherstellungsfunktion.
- Gewicht und Reserve sind Schätzungen. Achslasten, Stützlast und Zugfahrzeug gesondert prüfen. Ausgaben werden in Euro geführt. Karten benötigen Internet. Keine eingebaute Synchronisierung.
