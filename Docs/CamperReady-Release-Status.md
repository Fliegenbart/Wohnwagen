# CamperReady 1.0 für iPhone · 31. Dezember 2026

**Build 5 ist auf dem iPhone installiert und zu App Store Connect hochgeladen.** Die Geräteabfrage bestätigte Version 1.0 (5). Xcode meldete am 31. Dezember 2026 um 16:26 Uhr MEZ den erfolgreichen Upload und den Beginn der Verarbeitung. Im zuletzt bestätigten Versionsentwurf war noch Build 4 ausgewählt. Die Aufnahme auf dem echten Gerät, die Auswahl von Build 5, die Antwort und die erneute Einreichung sind offen.

Der UI-Test mit Build 4 hat einen Absturz nach dem Beenden des Scannerbeispiels und Schließen des Scanners ausgelöst. SwiftUI griff über eine alte Zeilenbindung auf einen bereits geleerten Index zu. Build 5 prüft die Identität des Dokuments und der Zeile bei jedem Zugriff. Derselbe Test erreicht jetzt nach dem Schließen die Camperhilfe und die Seite „Wasser“. Die 122 Tests je Sprache liefen ohne Fehler. Den separaten UI-Test mit einem gestarteten iPhone-Simulator und dem Ruby-Gem xcodeproj ausführen.

```sh
bash Scripts/ScannerUITest/run.sh "$SIMULATOR_UDID"
```

**Bisheriger Stand von Build 4.** Xcode meldete am 31. Dezember um 00:34 Uhr MEZ einen erfolgreichen regulären Upload. TestFlight zeigte anschließend „Bereit zur Übermittlung“. Im neu geladenen Versionsentwurf steht Build 4, automatische Veröffentlichung nach Genehmigung. Der Status ist „In Vorbereitung zur Übermittlung“.

[Versionsentwurf](https://appstoreconnect.apple.com/apps/6853715353/distribution/ios/version/inflight) · [Prüfbericht](https://appstoreconnect.apple.com/apps/6853715353/distribution/reviewsubmissions/details/22c8592e-d407-4139-9a51-676b580b29a9) · [TestFlight](https://appstoreconnect.apple.com/apps/6853715353/testflight/ios)

## Vor einer erneuten Übermittlung

Apple hat Build 3 am 30. Dezember unter Richtlinie 2.1 zurückgewiesen und sieben Informationen angefordert. Die Antworten auf Punkte 2 bis 7 stehen im Feld „Anmerkungen“ und in den [Store-Texten](App-Store-Metadata.md#app-review-notes). Apple verlangt zusätzlich eine Aufnahme vom echten Gerät und die Antworten im Nachrichtenthread. Der frühere Review ist durch den Upload allein nicht erledigt.

1. Auf einem echten iPhone mit aktuellem iOS die korrigierte Fassung testen. Vor der Aufnahme Mitteilungen ausblenden und nur fiktive Daten verwenden. Bestehende Daten behalten.
2. Aufnahme vor dem Öffnen starten, CamperReady vom Home-Bildschirm öffnen. „Ich miete einen Camper“ beim ersten Start oder in der Garage wählen. Eine Aufgabe abhaken, Camperhilfe zeigen, „Mietvertrag scannen“ und „Beispiel ausprobieren“ öffnen. Beispiel beenden und eine fiktive Angabe von Hand bestätigen. Falls möglich anschließend eine Reise, die Wasservorschau und die Packliste zeigen.
3. Video auf private Inhalte kontrollieren. Die Aufnahme privat für App Review bereitstellen und in den Anmerkungen und der Antwort mit Gerätemodell, iOS-Version und Build nennen. Alle sechs schriftlichen Antworten auch an den bestehenden Prüfthread senden. Bei der Übermittlung sicherstellen, dass die korrigierte Buildnummer mit der Aufnahme übereinstimmt. Keine privaten Videos ins Repository aufnehmen.
4. App-Store-Bilder mit der geprüften Serie unter App-Store/Screenshots-63 abgleichen. Beim Wechsel der englischen Galerie wurde der Mac im Dateidialog gesperrt. Vor der Übermittlung alle fünf englischen Bilder prüfen und nötigenfalls aus dem Ordner en hochladen. Die alte Serie ist in der Inhalts-Mediathek und im Git-Stand 510ce1c erhalten. Die drei anderen Galerien enthalten noch die bisherige Serie. Der ältere 6,9-Zoll-Satz dient nur als Vergleich.
5. Zwei Abstürze von Build 1 unter macOS 26.4.1 zeigen einen Zugriff auf den geschützten Stackbereich im SwiftUI-Rendering. Der Mac ist im Entwicklungsprofil nicht registriert, daher konnte der lokale Test von Build 4 auf dem Mac nicht starten. Die Mac-Vertriebseinstellung ist unverändert.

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
