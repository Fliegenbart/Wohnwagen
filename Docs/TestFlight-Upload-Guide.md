# CamperReady · Interner Test mit TestFlight

Der Store-Build 1.0 (4) verwendet die Kennung `com.camperready.app`. Die Installation auf dem gekoppelten iPhone erfolgt separat von TestFlight. Für den Stand der Prüfung siehe [Release-Status](CamperReady-Release-Status.md).

## Erste Installation über TestFlight

1. Auf dem iPhone [TestFlight](https://apps.apple.com/de/app/testflight/id899247664) installieren und die E-Mail-Einladung für CamperReady öffnen.
2. Auf „In TestFlight anzeigen“ tippen, die Einladung annehmen und Version 1.0 (4) auswählen, sobald sie der Testgruppe zugeordnet ist, und installieren. [Anleitung von Apple](https://testflight.apple.com/)
3. Vor dem Wechsel von der Entwicklungsinstallation wichtige Daten und Anhänge separat sichern. Den JSON-Export kann diese Version nicht wieder einlesen. Die vorhandene App nicht vorsorglich löschen.

## Weitere Builds für dieses Team

1. [CamperReady in App Store Connect](https://appstoreconnect.apple.com/apps/6853715353/testflight/ios) mit der bestehenden Kennung verwenden. Die SKU lautet `com.camperready.app`. Primärsprache ist Englisch (Vereinigtes Königreich).
2. Im Xcode-Organizer ein neues Archiv mit höherer Buildnummer wählen. Den Eintrag für den jeweiligen Stand anhand von Datum, Team und Bundle-ID prüfen.
3. Für einen gemeinsamen Test- und Store-Build **Distribute App → App Store Connect** verwenden. „TestFlight Internal Only“ ist auf interne Tests begrenzt.
4. Nach der Verarbeitung den neuen Build unter **TestFlight → CamperReady intern → Builds** manuell hinzufügen. Die automatische Verteilung ist ausgeschaltet. [Interne Tests bei Apple](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)

## Was beim ersten Test wichtig ist

Mit Beispieldaten starten. Ein Fahrzeug anlegen und die App erneut öffnen. Eine Reise mit zwei Nächten anlegen, den Wasserstand simulieren und nach dem Wechsel der Ansicht den gespeicherten Wert prüfen. In einer zweiten Reise eine neue Abfahrtsliste starten. Beim Rückwechsel muss der erste Fortschritt erhalten bleiben. Eine Ausgabe von 40 € soll bei zwei Nächten und ohne weitere Ausgaben 20 € pro Nacht ergeben. Eine Erinnerung, einen Beispielbeleg und den PDF-Export prüfen. Keine echten Fahrzeugpapiere für Fehlermeldungen verwenden.
