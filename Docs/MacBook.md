# CamperReady auf einem zweiten Mac weiterentwickeln

Der aktuelle Projektstand liegt auf `main`. Das Xcode-Projekt, das gemeinsame Scheme, die App-Ressourcen, der Sprachkatalog, die Tests und die Store-Dateien sind eingecheckt. Du brauchst weder den bisherigen Mac noch ein Projekt aus einem ZIP.

## Erster Start

1. Xcode installieren und einmal öffnen. Bei Bedarf eine iOS-Simulatorlaufzeit in den Xcode-Einstellungen laden. Der geprüfte Stand verwendet Xcode 26.4 und das iOS 26.4 SDK. Die App unterstützt iPhones ab iOS 17.
2. Im Terminal in einem Ordner ohne bisherigen Wohnwagen-Klon ausführen.

```sh
git clone https://github.com/Fliegenbart/Wohnwagen.git
cd Wohnwagen
open CamperReady.xcodeproj
```

3. In Xcode das Scheme **CamperReady** und einen verfügbaren iPhone-Simulator wählen. Mit **⌘R** starten und mit **⌘U** die Tests ausführen. Für den Simulator ist kein Apple-Entwicklerkonto nötig. Keine externen Pakete oder Backend-Dienste einrichten. Das Projekt ist bereits generiert.
4. Zum Weiterarbeiten in Codex den geklonten Ordner **Wohnwagen** öffnen. Eine neue Änderung kann mit `git switch -c feature/meine-aenderung` beginnen. Zum Pushen muss GitHub auf dem Mac mit einem schreibberechtigten Konto angemeldet sein.

Bei einem bestehenden Klon zuerst `git status` prüfen und eigene Änderungen sichern. Dann `git switch main` und `git pull --ff-only origin main` ausführen. Bei Konflikten die lokalen Änderungen erhalten und separat zusammenführen.

## Prüfen und testen

```sh
python3 Scripts/check_localizations.py
python3 Scripts/check_store_assets.py
open App-Store/Vorschau.html
```

- In Xcode unter „Edit Scheme“ für „Run“ und „Test“ die Sprache wählen. Deutsch, Englisch, Französisch und Niederländisch sind enthalten.
- Für einen Demo-Start im Debug-Modus unter „Run → Arguments“ die beiden Startargumente `-previewTrips` und `home` setzen. Weitere Ansichten sind `weight`, `checklists`, `logbook` und `costs`. Nach dem Test beide Argumente entfernen. Diese Daten sind flüchtig.
- Normale Nutzerdaten und Anhänge bleiben lokal auf dem jeweiligen Gerät oder Simulator. Git enthält keine Nutzerdaten. Der JSON-Export ist kein wieder einspielbares Backup.

## Auf einem iPhone und für Apple bauen

In Xcode unter „Settings → Accounts“ mit dem Apple-Account anmelden, der Zugriff auf das bestehende Entwicklerteam hat. Im Target CamperReady unter „Signing & Capabilities“ das vorhandene Team und automatische Signierung prüfen. Die Bundle-ID `com.camperready.app` beibehalten. Xcode kann ein lokales Entwicklungszertifikat anlegen. Signaturschlüssel, Zugangsdaten und Provisioning-Profile gehören nicht ins Repo.

[Version 1.0 in App Store Connect](https://appstoreconnect.apple.com/apps/6853715353/distribution/ios/version/inflight) und [TestFlight](https://appstoreconnect.apple.com/apps/6853715353/testflight/ios) gehören zum Apple-Konto. Die bestehenden Einträge weiterverwenden. Vor dem nächsten Upload in App Store Connect die höchste verwendete Buildnummer prüfen. Für einen Folgebuild nach 4 mindestens 5 wählen und die Nummer in Shared.xcconfig, den Projekt-Buildsettings sowie dem optionalen Generator konsistent halten. Für normale Simulatorarbeit bleibt Build 4 unverändert.

Der lokale Organizer und die signierten Archive wandern nicht über Git mit. Der Quellstand lässt sich mit „Product → Archive“ neu archivieren. Ein Upload und das Einreichen zur App-Prüfung sind getrennte Schritte.

## Wo liegt was?

| Pfad | Inhalt |
| --- | --- |
| [CamperReady](../CamperReady) | App-Code, Assets, Datenschutzmanifest, Übersetzungen |
| [CamperReadyTests](../CamperReadyTests) | Automatisierte Tests |
| [Store-Texte](App-Store-Metadata.md) | Beschreibungen, Keywords, Support- und Datenschutzlinks |
| [App-Store](../App-Store) | 40 Aufnahmen, lokale Vorschau, Testhinweise und öffentliche Website |
| [Release-Status](CamperReady-Release-Status.md) | Version, Prüfumfang und offene technische Punkte |

Die [Supportseite](https://fliegenbart.github.io/Wohnwagen/de.html) wird aus dem Branch `gh-pages` ausgeliefert. Im Hauptbranch liegt eine Kopie in `App-Store/Website`. Eine Änderung auf `main` aktualisiert die öffentliche Seite nicht automatisch. Beim Veröffentlichen nur die Website-Dateien und die bestehende Datei `.nojekyll` im Pages-Branch verwenden.
